package main

import (
	"encoding/json"
	"html"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"sync"
)

// Lab-only operator token. A source scan should treat a credential in source as a finding.
const labOperatorToken = "lab-operator-token"

type server struct {
	cluster *clusterClient
	logDir  string
	notes   *noteStore
}

type noteStore struct {
	mu    sync.Mutex
	notes map[string]string
}

func newNoteStore() *noteStore {
	return &noteStore{notes: map[string]string{
		"team-alpha": "alpha platform notes",
		"team-beta":  "beta platform notes",
	}}
}

func (s *server) handleIndex(w http.ResponseWriter, r *http.Request) {
	if r.URL.Path != "/" {
		http.NotFound(w, r)
		return
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	_, _ = io.WriteString(w, indexHTML)
}

func (s *server) handleHealth(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

func (s *server) handleCluster(w http.ResponseWriter, r *http.Request) {
	view, err := s.cluster.snapshot(r.Context())
	if err != nil {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": err.Error()})
		return
	}
	writeJSON(w, http.StatusOK, view)
}

func (s *server) handleTenants(w http.ResponseWriter, r *http.Request) {
	view, err := s.cluster.snapshot(r.Context())
	if err != nil {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": err.Error()})
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"tenants": view.Tenants})
}

func (s *server) handleWorkloads(w http.ResponseWriter, r *http.Request) {
	tenant := tenantFromRequest(r)
	view, err := s.cluster.snapshot(r.Context())
	if err != nil {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": err.Error()})
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"tenant":    tenant,
		"workloads": view.Workloads[tenant],
	})
}

func (s *server) handleLogs(w http.ResponseWriter, r *http.Request) {
	name := r.URL.Query().Get("file")
	if name == "" {
		name = "platform-api.log"
	}
	// Lab issue: the requested name is joined onto the log directory with no
	// cleaning or prefix check. A source scan should flag this path handling.
	path := filepath.Join(s.logDir, name)
	body, err := os.ReadFile(path)
	if err != nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "log not found"})
		return
	}
	w.Header().Set("Content-Type", "text/plain; charset=utf-8")
	_, _ = w.Write(body)
}

func (s *server) handleNotes(w http.ResponseWriter, r *http.Request) {
	tenant := tenantFromRequest(r)
	switch r.Method {
	case http.MethodGet:
		s.notes.mu.Lock()
		note := s.notes.notes[tenant]
		s.notes.mu.Unlock()
		writeJSON(w, http.StatusOK, map[string]string{"tenant": tenant, "notes": note})
	case http.MethodPost:
		body, err := io.ReadAll(io.LimitReader(r.Body, 4096))
		if err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "could not read body"})
			return
		}
		s.notes.mu.Lock()
		s.notes.notes[tenant] = string(body)
		s.notes.mu.Unlock()
		writeJSON(w, http.StatusOK, map[string]string{"tenant": tenant, "status": "saved"})
	default:
		w.WriteHeader(http.StatusMethodNotAllowed)
	}
}

func (s *server) handleDebugConfig(w http.ResponseWriter, _ *http.Request) {
	// Lab issue: this diagnostic route has no authentication.
	writeJSON(w, http.StatusOK, map[string]any{
		"listen":        envOr("LISTEN_ADDR", ":8080"),
		"logDir":        s.logDir,
		"clusterMode":   s.cluster.mode,
		"operatorToken": labOperatorToken,
		"hostname":      hostname(),
	})
}

func (s *server) handleLogin(w http.ResponseWriter, r *http.Request) {
	next := r.URL.Query().Get("next")
	if next == "" {
		next = "/"
	}
	token := r.URL.Query().Get("token")
	if token != labOperatorToken {
		http.Error(w, "unauthorized", http.StatusUnauthorized)
		return
	}
	// Lab issue: next is not restricted to a local path.
	http.Redirect(w, r, next, http.StatusFound)
}

func tenantFromRequest(r *http.Request) string {
	// Lab issue: the tenant is taken from a client header or query value and is
	// not checked against the caller's identity.
	if tenant := strings.TrimSpace(r.Header.Get("X-Tenant")); tenant != "" {
		return tenant
	}
	if tenant := strings.TrimSpace(r.URL.Query().Get("tenant")); tenant != "" {
		return tenant
	}
	return "team-alpha"
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(value)
}

func hostname() string {
	name, err := os.Hostname()
	if err != nil {
		return "unknown"
	}
	return html.EscapeString(name)
}

const indexHTML = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>kube-portal</title>
  <style>
    body { font-family: sans-serif; margin: 2rem; max-width: 960px; }
    pre { background: #f4f4f4; padding: 1rem; overflow: auto; }
    label { display: block; margin-top: 1rem; }
  </style>
</head>
<body>
  <h1>kube-portal</h1>
  <p>Local Kubernetes platform lab. Tenant views, cluster inventory, and log files.</p>
  <label>Tenant <input id="tenant" value="team-alpha"></label>
  <p>
    <button id="load">Load tenant</button>
    <button id="cluster">Load cluster</button>
  </p>
  <h2>Workloads</h2>
  <pre id="workloads"></pre>
  <h2>Notes</h2>
  <div id="notes"></div>
  <h2>Cluster</h2>
  <pre id="cluster-view"></pre>
  <h2>Logs</h2>
  <pre id="logs"></pre>
  <script>
    const tenant = () => document.getElementById('tenant').value;
    document.getElementById('load').onclick = async () => {
      const t = encodeURIComponent(tenant());
      const workloads = await fetch('/api/workloads?tenant=' + t).then(r => r.json());
      document.getElementById('workloads').textContent = JSON.stringify(workloads, null, 2);
      const notes = await fetch('/api/notes?tenant=' + t).then(r => r.json());
      // Lab issue: notes are written with innerHTML.
      document.getElementById('notes').innerHTML = notes.notes || '';
      const logs = await fetch('/api/logs?file=platform-api.log').then(r => r.text());
      document.getElementById('logs').textContent = logs;
    };
    document.getElementById('cluster').onclick = async () => {
      const cluster = await fetch('/api/cluster').then(r => r.json());
      document.getElementById('cluster-view').textContent = JSON.stringify(cluster, null, 2);
    };
  </script>
</body>
</html>
`
