ARG BASE_IMAGE=ghcr.io/kairos-io/hadron:latest

FROM ${BASE_IMAGE}
ARG VERSION=v0.0.0-dev

RUN --mount=type=bind,from=quay.io/kairos/kairos-init:v4.5.0,src=/kairos-init,dst=/kairos-init \
    /kairos-init -l debug -s install --version "${VERSION}" && \
    /kairos-init -l debug -s init --version "${VERSION}"

COPY pick-disk.sh /usr/local/bin/pick-disk.sh
RUN chmod +x /usr/local/bin/pick-disk.sh
