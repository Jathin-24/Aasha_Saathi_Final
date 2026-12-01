# Builds the Flutter web app and serves it with nginx. No keys required.
FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git unzip xz-utils zip && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch 3.50.1 https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --enable-web && flutter precache --web
WORKDIR /app
COPY pubspec.yaml ./
RUN flutter pub get
COPY . .
ARG BACKEND_URL=""
# --no-web-resources-cdn bundles the rendering engine so no CDN is needed.
RUN flutter build web --release --no-web-resources-cdn --dart-define=BACKEND_URL=${BACKEND_URL}

FROM nginx:1.27-alpine
COPY deployment/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
