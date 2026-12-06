package main

import (
	"log/slog"
	"net/http"
	"os"
)

const snapshot = `[
  {"employee_id": "E004", "status": "active", "department": "Retail"},
  {"employee_id": "E002", "status": "active", "department": "Finance"},
  {"employee_id": "E005", "status": "inactive", "department": "Finance"},
  {"employee_id": "E003", "status": "inactive", "department": "Retail"},
  {"employee_id": "E001", "status": "active", "department": "Retail"}
]`

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	http.HandleFunc("GET /snapshot", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(snapshot))
	})

	if err := http.ListenAndServe(":"+port, nil); err != nil {
		slog.Error("Error starting server", slog.String("port", port), slog.String("error", err.Error()))

		os.Exit(1)
	}
}
