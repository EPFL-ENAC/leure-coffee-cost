FROM node:22-alpine AS build-stage
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY index.html ./
COPY tsconfig*.json vite.config.ts ./
COPY public ./public
COPY src ./src
RUN npm run build

# nginx as uid 101 on port 8080. The digest pins the content of the tag.
FROM nginx/nginx-unprivileged:stable-alpine-slim@sha256:2f4941bde3c236817a85477f838e0a327cca4f221a20d01bcd49d5b34153636f AS production-stage

# The alpine base lags the package repository of Alpine: take every fixed package.
USER root
RUN apk upgrade --no-cache
USER 101

# Which dataset this deployment shows, see public/data/<dataset>
ENV DATASET=epfl
COPY --chown=101:101 --from=build-stage /app/dist /usr/share/nginx/html
# nginx runs envsubst on the templates at start, so DATASET lands in config.json
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
EXPOSE 8080
