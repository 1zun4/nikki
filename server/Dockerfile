FROM rust:1.101-trixie AS forge
ENV PATH=/root/.forge/bin:$PATH
RUN curl --proto '=https' --tlsv1.2 -fsSL https://raw.githubusercontent.com/0xtlt/forge/v0.3.0/install.sh \
    | sh -s -- --version v0.3.0
WORKDIR /app

FROM forge AS planner
COPY . .
RUN forge docker prepare --recipe-path recipe.json

FROM forge AS builder
COPY --from=planner /app/recipe.json recipe.json
RUN forge docker cook --release --locked --recipe-path recipe.json
COPY . .
RUN forge build --release --locked && cp target/release/nikki-server /nikki-server

FROM debian:trixie-slim
RUN useradd --system --uid 10001 --no-create-home nikki && install -d -o nikki /data
COPY --from=builder /nikki-server /usr/local/bin/nikki-server
USER nikki
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=1m CMD ["bash", "-c", ": < /dev/tcp/127.0.0.1/8080"]
ENTRYPOINT ["nikki-server"]
