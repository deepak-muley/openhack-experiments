package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

func testServer(t *testing.T) *server {
	t.Helper()
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "platform-api.log"), []byte("ok\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	return &server{
		cluster: &clusterClient{mode: "demo"},
		logDir:  dir,
		notes:   newNoteStore(),
	}
}

func TestHealthAndTenants(t *testing.T) {
	srv := testServer(t)
	req := httptest.NewRequest(http.MethodGet, "/healthz", nil)
	rec := httptest.NewRecorder()
	srv.handleHealth(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("health status %d", rec.Code)
	}

	req = httptest.NewRequest(http.MethodGet, "/api/tenants", nil)
	rec = httptest.NewRecorder()
	srv.handleTenants(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("tenants status %d", rec.Code)
	}
	var payload struct {
		Tenants []string `json:"tenants"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &payload); err != nil {
		t.Fatal(err)
	}
	if len(payload.Tenants) != 2 {
		t.Fatalf("expected 2 demo tenants, got %v", payload.Tenants)
	}
}

func TestDefaultLogFile(t *testing.T) {
	srv := testServer(t)
	req := httptest.NewRequest(http.MethodGet, "/api/logs", nil)
	rec := httptest.NewRecorder()
	srv.handleLogs(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("logs status %d", rec.Code)
	}
	if rec.Body.String() != "ok\n" {
		t.Fatalf("unexpected log body %q", rec.Body.String())
	}
}
