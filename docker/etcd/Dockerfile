FROM alpine:3.19

ARG ETCD_VERSION=v3.5.12

RUN apk add --no-cache curl bash

RUN curl -fsSL https://github.com/etcd-io/etcd/releases/download/${ETCD_VERSION}/etcd-${ETCD_VERSION}-linux-amd64.tar.gz \
    | tar -xz --strip-components=1 -C /usr/local/bin \
        etcd-${ETCD_VERSION}-linux-amd64/etcd \
        etcd-${ETCD_VERSION}-linux-amd64/etcdctl

RUN chmod +x /usr/local/bin/etcd /usr/local/bin/etcdctl

EXPOSE 2379 2380

CMD ["etcd"]
