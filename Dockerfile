# Imagem única com o site (Flutter web) e a API (Dart) juntos.
# O servidor entrega o site em / e a API em /api, na mesma origem.
#
#   docker build -t sororidade .
#   docker run -p 8080:8080 -e DATABASE_URL=postgresql://... sororidade

# ---------- 0. Flutter (mesma versão usada no desenvolvimento) ----------
FROM debian:bookworm-slim AS flutter
RUN apt-get update \
 && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates \
 && rm -rf /var/lib/apt/lists/*
ARG FLUTTER_VERSION=3.47.7
RUN curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    | tar -xJ -C / \
 && git config --global --add safe.directory /flutter
ENV PATH="/flutter/bin:$PATH"
RUN flutter config --no-analytics && flutter precache --web

# ---------- 1. site Flutter ----------
FROM flutter AS web
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
RUN flutter build web --release --dart-define=API_URL=/api

# ---------- 2. API compilada ----------
FROM flutter AS api
WORKDIR /server
COPY server/pubspec.yaml server/pubspec.lock ./
RUN dart pub get
COPY server/ ./
RUN dart compile exe bin/servidor.dart -o /servidor

# ---------- 3. imagem final ----------
FROM debian:bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY --from=api /servidor /app/servidor
COPY --from=web /app/build/web /app/web
ENV WEB_DIR=/app/web \
    PORT=8080
EXPOSE 8080
CMD ["/app/servidor"]
