FROM docker.io/library/debian:bookworm-slim AS compiler
RUN apt-get update && apt-get install -y --no-install-recommends gcc libc6-dev libsqlite3-dev make git curl ca-certificates libstdc++6 && rm -rf /var/lib/apt/lists/*
WORKDIR /build
COPY scripts/bootstrap.sh scripts/kurt.sh scripts/
ENV PATH="/opt/iyi/bin:${PATH}"
RUN bash scripts/bootstrap.sh /opt/iyi && bash scripts/kurt.sh /opt/iyi
COPY iyi.mod version.iyi ./
COPY engine engine
COPY cmd cmd
RUN iyi build --release cmd/dal.iyi -o /usr/local/bin/dal
COPY web web
RUN cd web && kurt build

FROM docker.io/library/debian:bookworm-slim
LABEL org.opencontainers.image.source="https://github.com/xRookieFight/dal" org.opencontainers.image.description="Dal web host and command line client" org.opencontainers.image.licenses="Apache-2.0"
RUN apt-get update && apt-get install -y --no-install-recommends libsqlite3-0 ca-certificates && rm -rf /var/lib/apt/lists/*
COPY --from=compiler /usr/local/bin/dal /usr/local/bin/dal
COPY --from=compiler /build/web/bin/web /app/bin/web
COPY --from=compiler /build/web/public /app/public
RUN mkdir /data && chown 10001:10001 /data
ENV KURT_ENV=production DAL_HOST=0.0.0.0 DAL_DATA=/data/repos KURT_STORAGE=/data/storage DATABASE_URL=sqlite3:/data/site.sqlite3
USER 10001:10001
WORKDIR /app
EXPOSE 8080
CMD ["sh", "-c", "bin/web db:migrate && exec bin/web -p 8080"]
