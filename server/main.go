package main

import (
	"log/slog"
	"net/http"
	"os"
	"strings"

	authenticationv1 "k8s.io/api/authentication/v1"
	authzv1 "k8s.io/api/authorization/v1"
	metav1 "k8s.io/apimachinery/pkg/apis/meta/v1"
	"k8s.io/client-go/kubernetes"
	"k8s.io/client-go/rest"
)

func main() {
	kubeCfg, err := rest.InClusterConfig()
	if err != nil {
		slog.Error("Error creating cluster config", slog.String("error", err.Error()))
		os.Exit(1)
	}

	cs, err := kubernetes.NewForConfig(kubeCfg)
	if err != nil {
		slog.Error("Error creating clientset", slog.String("error", err.Error()))
		os.Exit(1)
	}

	namespace := os.Getenv("POD_NAMESPACE")
	if namespace == "" {
		slog.Error("POD_NAMESPACE not set")
		os.Exit(1)
	}

	http.Handle("GET /snapshot", auth(cs, namespace, http.HandlerFunc(hrSnapshot)))

	if err := http.ListenAndServe(":8080", nil); err != nil {
		slog.Error("Error starting server on :8080", slog.String("error", err.Error()))

		os.Exit(1)
	}
}

func auth(cs kubernetes.Interface, namespace string, next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		authHeader := r.Header.Get("Authorization")
		authToken := strings.TrimPrefix(authHeader, "Bearer ")
		if !strings.HasPrefix(authHeader, "Bearer ") || authToken == "" {
			slog.Warn("Invalid token", slog.Bool("has_token", authToken != ""))
			w.WriteHeader(http.StatusUnauthorized)
			return
		}

		review, err := cs.AuthenticationV1().TokenReviews().Create(r.Context(),
			&authenticationv1.TokenReview{
				Spec: authenticationv1.TokenReviewSpec{
					Token:     authToken,
					Audiences: []string{"hr-server"},
				},
			},
			metav1.CreateOptions{})
		if err != nil {
			slog.Warn("Error creating token review", slog.String("error", err.Error()))
			w.WriteHeader(http.StatusInternalServerError)
			return
		}

		if !review.Status.Authenticated {
			slog.Warn("Not authenticated",
				slog.String("reason", review.Status.Error))
			w.WriteHeader(http.StatusUnauthorized)
			return
		}

		user := review.Status.User
		slog.Info("Authenticated",
			slog.String("username", user.Username))

		sar, err := cs.AuthorizationV1().SubjectAccessReviews().Create(r.Context(),
			&authzv1.SubjectAccessReview{
				Spec: authzv1.SubjectAccessReviewSpec{
					User:   user.Username,
					Groups: user.Groups,
					UID:    user.UID,
					ResourceAttributes: &authzv1.ResourceAttributes{
						Namespace: namespace,
						Group:     "hr.wi-lab.io",
						Resource:  "snapshots",
						Verb:      "get",
					},
				},
			}, metav1.CreateOptions{})
		if err != nil {
			slog.Warn("Error creating subject review access",
				slog.String("error", err.Error()),
				slog.String("username", user.Username))
			w.WriteHeader(http.StatusInternalServerError)
			return
		}

		if !sar.Status.Allowed {
			slog.Warn("Not authorized",
				slog.String("reason", sar.Status.Reason),
				slog.String("username", user.Username),
				slog.Any("groups", user.Groups))
			w.WriteHeader(http.StatusForbidden)
			return
		}

		slog.Info("Authorized", slog.String("username", user.Username))

		next.ServeHTTP(w, r)
	})
}

func hrSnapshot(w http.ResponseWriter, r *http.Request) {
	w.Header().Add("Content-Type", "application/json")

	_, err := w.Write([]byte(`[
  {"employee_id": "E004", "status": "active", "department": "Retail"},
  {"employee_id": "E002", "status": "active", "department": "Finance"},
  {"employee_id": "E005", "status": "inactive", "department": "Finance"},
  {"employee_id": "E003", "status": "inactive", "department": "Retail"},
  {"employee_id": "E001", "status": "active", "department": "Retail"}
		]`))
	if err != nil {
		slog.WarnContext(r.Context(), "Writing snapshot", slog.String("error", err.Error()))
	}
}
