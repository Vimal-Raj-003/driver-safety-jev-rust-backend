FROM rust:1-bookworm AS builder
WORKDIR /app
ENV CARGO_PROFILE_RELEASE_STRIP=symbols

# Cache dependencies layer first
COPY Cargo.toml Cargo.lock ./
RUN mkdir src && echo "fn main() {}" > src/main.rs && cargo build --release && rm -rf src

# Build application code
COPY assets ./assets
COPY migrations ./migrations
COPY src ./src
RUN touch src/main.rs && cargo build --release

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=builder /app/target/release/driver_safety_backend /app/driver_safety_backend
EXPOSE 8090
CMD ["/app/driver_safety_backend"]
