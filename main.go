package main

import (
    "encoding/json"
    "fmt"
    "log"
    "net/http"
    "os"
    "time"
)

type Simple struct {
    Name        string
    Description string
    Url         string
}

func handler(w http.ResponseWriter, r *http.Request) {
    simple := Simple{"Hello", "World", r.Host}

    jsonOutput, _ := json.Marshal(simple)

    w.Header().Set("Content-Type", "application/json")

    fmt.Fprintln(w, string(jsonOutput))
}

// healthcheck is used by the Docker HEALTHCHECK: the final image is
// distroless (no shell, wget or curl), so the binary probes itself.
func healthcheck() {
    client := http.Client{Timeout: 2 * time.Second}
    resp, err := client.Get("http://localhost:4444/")
    if err != nil || resp.StatusCode != http.StatusOK {
        os.Exit(1)
    }
    os.Exit(0)
}

func main() {
    if len(os.Args) > 1 && os.Args[1] == "-healthcheck" {
        healthcheck()
    }
    fmt.Println("Server started on port 4444")
    http.HandleFunc("/", handler)
    log.Fatal(http.ListenAndServe(":4444", nil))
}
