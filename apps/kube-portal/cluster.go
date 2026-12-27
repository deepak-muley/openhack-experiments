package main

import (
	"context"
	"crypto/tls"
	"crypto/x509"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"strings"
	"time"
)

type clusterClient struct {
	mode       string
	baseURL    string
	token      string
	httpClient *http.Client
}

type clusterSnapshot struct {
	Mode      string              `json:"mode"`
	Tenants   []string            `json:"tenants"`
	Workloads map[string][]string `json:"workloads"`
	Nodes     []string            `json:"nodes,omitempty"`
}

func newClusterClient() *clusterClient {
	host := os.Getenv("KUBERNETES_SERVICE_HOST")
	port := os.Getenv("KUBERNETES_SERVICE_PORT")
	tokenPath := "/var/run/secrets/kubernetes.io/serviceaccount/token"
	caPath := "/var/run/secrets/kubernetes.io/serviceaccount/ca.crt"
	if host == "" || port == "" {
		return &clusterClient{mode: "demo"}
	}
	token, err := os.ReadFile(tokenPath)
	if err != nil {
		return &clusterClient{mode: "demo"}
	}
	tlsConfig := &tls.Config{MinVersion: tls.VersionTLS12}
	if ca, err := os.ReadFile(caPath); err == nil {
		pool := x509.NewCertPool()
		if pool.AppendCertsFromPEM(ca) {
			tlsConfig.RootCAs = pool
		}
	}
	return &clusterClient{
		mode:    "in-cluster",
		baseURL: fmt.Sprintf("https://%s:%s", host, port),
		token:   strings.TrimSpace(string(token)),
		httpClient: &http.Client{
			Timeout: 8 * time.Second,
			Transport: &http.Transport{
				TLSClientConfig: tlsConfig,
			},
		},
	}
}

func (c *clusterClient) snapshot(ctx context.Context) (clusterSnapshot, error) {
	if c.mode != "in-cluster" {
		return demoSnapshot(), nil
	}
	namespaces, err := c.listNames(ctx, "/api/v1/namespaces")
	if err != nil {
		return clusterSnapshot{}, err
	}
	tenants := make([]string, 0)
	workloads := map[string][]string{}
	for _, ns := range namespaces {
		if !strings.HasPrefix(ns, "team-") {
			continue
		}
		tenants = append(tenants, ns)
		deploys, err := c.listNames(ctx, "/apis/apps/v1/namespaces/"+ns+"/deployments")
		if err != nil {
			return clusterSnapshot{}, err
		}
		workloads[ns] = deploys
	}
	nodes, _ := c.listNames(ctx, "/api/v1/nodes")
	return clusterSnapshot{
		Mode:      c.mode,
		Tenants:   tenants,
		Workloads: workloads,
		Nodes:     nodes,
	}, nil
}

func (c *clusterClient) listNames(ctx context.Context, path string) ([]string, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, c.baseURL+path, nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("Authorization", "Bearer "+c.token)
	resp, err := c.httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	body, err := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if err != nil {
		return nil, err
	}
	if resp.StatusCode >= 300 {
		return nil, fmt.Errorf("kubernetes %s: %s", path, resp.Status)
	}
	var payload struct {
		Items []struct {
			Metadata struct {
				Name string `json:"name"`
			} `json:"metadata"`
		} `json:"items"`
	}
	if err := json.Unmarshal(body, &payload); err != nil {
		return nil, err
	}
	names := make([]string, 0, len(payload.Items))
	for _, item := range payload.Items {
		names = append(names, item.Metadata.Name)
	}
	return names, nil
}

func demoSnapshot() clusterSnapshot {
	return clusterSnapshot{
		Mode:    "demo",
		Tenants: []string{"team-alpha", "team-beta"},
		Workloads: map[string][]string{
			"team-alpha": {"alpha-web", "alpha-worker"},
			"team-beta":  {"beta-web", "beta-worker"},
		},
	}
}
