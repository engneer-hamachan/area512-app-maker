FROM debian:trixie-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends openssh-client \
  && rm -rf /var/lib/apt/lists/*

COPY send.sh /usr/local/bin/send-cardputerzero
RUN chmod +x /usr/local/bin/send-cardputerzero

WORKDIR /workspace

ENTRYPOINT ["send-cardputerzero"]
