package main

import (
	"log"
	"net/http"
	"os"
	"time"
)

func main() {
	addr := envOr("LISTEN_ADDR", ":8080")
	logDir := envOr("LOG_DIR", "sample-logs")
	cluster := newClusterClient()

	srv := &server{
		cluster: cluster,
		logDir:  logDir,
		notes:   newNoteStore(),
	}

	mux := http.NewServeMux()
	mux.HandleFunc("/", srv.handleIndex)
	mux.HandleFunc("/healthz", srv.handleHealth)
	mux.HandleFunc("/api/cluster", srv.handleCluster)
	mux.HandleFunc("/api/tenants", srv.handleTenants)
	mux.HandleFunc("/api/workloads", srv.handleWorkloads)
	mux.HandleFunc("/api/logs", srv.handleLogs)
	mux.HandleFunc("/api/notes", srv.handleNotes)
	mux.HandleFunc("/debug/config", srv.handleDebugConfig)
	mux.HandleFunc("/login", srv.handleLogin)

	httpServer := &http.Server{
		Addr:              addr,
		Handler:           mux,
		ReadHeaderTimeout: 5 * time.Second,
	}
	log.Printf("kube-portal listening on %s cluster=%s", addr, cluster.mode)
	if err := httpServer.ListenAndServe(); err != nil && err != http.ErrServerClosed {
		log.Fatal(err)
	}
}

func envOr(key, fallback string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return fallback
}
