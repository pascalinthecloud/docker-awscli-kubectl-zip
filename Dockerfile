# Both tools come from their official images, so Renovate can update them.
# kubectl: keep within one minor version of the cluster.
FROM --platform=linux/amd64 registry.k8s.io/kubectl:v1.36.6@sha256:0650805141538d13ccbb6bb9e0dd647bc415bc002898357970211c4d47224396 AS kubectl
FROM --platform=linux/amd64 amazon/aws-cli:2.44.5@sha256:ac9e777bb646806860458cb4f10d89301e3208f3c0e8d44dc20fc47af12d0835 AS awscli

# Use Debian slim as the base image
FROM --platform=linux/amd64 debian:bookworm-slim

# Set non-interactive mode for apt
ENV DEBIAN_FRONTEND=noninteractive

# Install dependencies and set UTF-8 locale
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        p7zip-full \
        unzip \
        xxd \
        locales && \
    echo "en_US.UTF-8 UTF-8" > /etc/locale.gen && \
    locale-gen && \
    update-locale LANG=en_US.UTF-8 && \
    rm -rf /var/lib/apt/lists/*

# Set UTF-8 environment variables
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# Install AWS CLI and kubectl
COPY --from=awscli /usr/local/aws-cli /usr/local/aws-cli
RUN ln -s /usr/local/aws-cli/v2/current/bin/aws /usr/local/bin/aws
COPY --from=kubectl /bin/kubectl /usr/local/bin/kubectl

# Since 2.23 the AWS CLI adds CRC checksums to every upload, which some
# S3-compatible storage rejects. Only send them where S3 requires it, as before.
ENV AWS_REQUEST_CHECKSUM_CALCULATION=when_required
ENV AWS_RESPONSE_CHECKSUM_VALIDATION=when_required

# Create a non-root user and home directory
RUN useradd -m -s /bin/bash paperless-backup

# Verify installation
RUN aws --version && \
    kubectl version --client

# Switch to non-root user
USER paperless-backup

# Default command
CMD ["bash"]
