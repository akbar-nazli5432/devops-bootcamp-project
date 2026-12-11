# Multi-stage build of the Infratify/ship microsite.
# Stage 1 builds the static site with Node, stage 2 serves it with nginx on port 80.

FROM node:22-alpine AS build
RUN apk add --no-cache git
ARG SHIP_REPO=https://github.com/Infratify/ship.git
ARG VITE_CALLSIGN=akbar
ENV VITE_CALLSIGN=${VITE_CALLSIGN}
WORKDIR /src
RUN git clone --depth 1 ${SHIP_REPO} .
# Your own ship settings override the upstream defaults
COPY ship.config.json ./ship.config.json
RUN npm ci && npm test && npm run build

FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1
