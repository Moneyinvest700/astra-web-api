# OpenAI-compatible API in front of the ChatGPT web backend (aurora).
# Builds aurora at a pinned commit and applies the Astra patch.
FROM golang:1.27-bookworm AS build
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
RUN git clone https://github.com/aurora-develop/aurora.git . \
    && git checkout 73995da841741bfa94e4b3da3b5c13c7ce3185cc
COPY astra.patch /tmp/astra.patch
RUN git apply /tmp/astra.patch
RUN go build -o /out/aurora .

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /out/aurora /app/aurora
COPY start.sh /app/start.sh
RUN chmod +x /app/start.sh
ENV SERVER_HOST=0.0.0.0
EXPOSE 8080
CMD ["/app/start.sh"]
