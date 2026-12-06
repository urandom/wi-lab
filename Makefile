SERVER_DIR  := server
SERVER_NAME := hr-server

CLIENT_DIR  := ../on-exercise
CLIENT_NAME := reconciler

# image-srcs returns the files an image is built from: the non-test Go sources
# of directory $(1), its module files and Dockerfile, plus any extra files in
# $(2) that the Dockerfile copies.
image-srcs = $(sort \
	$(shell find $(1) -type f -name '*.go' ! -name '*_test.go' -not -path '*/.git/*') \
	$(wildcard $(1)/go.mod $(1)/go.sum $(1)/Dockerfile $(1)/.dockerignore) \
	$(2))

# image-tag hashes the names and contents of the files in $(1). Any change to
# the code, the dependencies or the Dockerfile gives a new tag, which changes
# the Terraform variable and makes kind_load and the workloads pick up the new
# image. Unchanged sources give the same tag, so Terraform sees no change.
image-tag = $(shell sha256sum $(1) | sha256sum | cut -c1-12)

SERVER_IMAGE := $(SERVER_NAME):$(call image-tag,$(call image-srcs,$(SERVER_DIR)))
CLIENT_IMAGE := $(CLIENT_NAME):$(call image-tag,$(call image-srcs,$(CLIENT_DIR),$(CLIENT_DIR)/demo/app.json $(CLIENT_DIR)/policy.json))

GCP_SERVER_IMAGE := us-central1-docker.pkg.dev/wi-lab/wi-lab/hr-server:v1
GCP_CLIENT_IMAGE := us-central1-docker.pkg.dev/wi-lab/wi-lab/hr-client:v1

# Terraform loads *.auto.tfvars from the module directory automatically.
TFVARS := workloads/images.auto.tfvars

.PHONY: images image image-server image-client print-images gcp-containers gcp-artifact-auth

## images: build both images and point Terraform's image variables at them
images: image-server image-client
	printf 'server_image = "%s"\nclient_image = "%s"\n' '$(SERVER_IMAGE)' '$(CLIENT_IMAGE)' > $(TFVARS)
	@echo "Wrote $(TFVARS):"
	@cat $(TFVARS)

## image: alias for images
image: images

image-server:
	docker build -t $(SERVER_IMAGE) $(SERVER_DIR)

image-client:
	docker build -t $(CLIENT_IMAGE) $(CLIENT_DIR)

## print-images: show the tags the current sources would get
print-images:
	@echo $(SERVER_IMAGE)
	@echo $(CLIENT_IMAGE)


gcp-artifact-auth:
	gcloud auth configure-docker us-central1-docker.pkg.dev

gcp-containers: gcp-artifact-auth
	docker build --platform linux/amd64 -t $(GCP_SERVER_IMAGE) -f gcp/server/Dockerfile gcp/server
	docker build --platform linux/amd64 -t $(GCP_CLIENT_IMAGE) -f $(CLIENT_DIR)/Dockerfile $(CLIENT_DIR)
	docker push $(GCP_SERVER_IMAGE)
	docker push $(GCP_CLIENT_IMAGE)
