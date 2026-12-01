# Same Rust version as rust-toolchain.toml. Change both together.
FROM rust:1.100-slim-trixie AS builder

WORKDIR /build

# Layer 1: compile the dependencies only.
# Only the manifests are copied, with a placeholder main.rs, so Docker reuses
# this layer until Cargo.toml or Cargo.lock changes.
COPY Cargo.toml Cargo.lock ./
RUN mkdir src \
    && echo 'fn main() {}' > src/main.rs \
    && cargo build --release --locked \
    && rm -rf src

# Layer 2: compile our own code against the dependencies built above.
COPY src ./src
# touch: Cargo decides what to rebuild by file time, and the real main.rs can
# be older than the placeholder build.
RUN touch src/main.rs && cargo build --release --locked

FROM debian:trixie-slim

# curl is here only for the container health check.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --system --uid 10001 --no-create-home app
COPY --from=builder /build/target/release/gateway /usr/local/bin/gateway
USER app

EXPOSE 8080
CMD ["gateway"]
