# Cloud Run image.
# Stage 1: Node — pin govuk-frontend and compile Sass.
# Stage 2: Lean — elan + lake build of govuk-example.
# Stage 3: Runtime — binary plus Frontend assets and baseline policy.

FROM node:22-bookworm AS styles
WORKDIR /build
COPY package.json package-lock.json ./
RUN npm ci
COPY styles ./styles
COPY scripts ./scripts
RUN npm run build:styles

FROM debian:bookworm AS build
WORKDIR /src
RUN apt-get update \
  && apt-get install -y --no-install-recommends curl ca-certificates git gcc g++ \
  && rm -rf /var/lib/apt/lists/*
ENV ELAN_HOME=/root/.elan \
    PATH=/root/.elan/bin:$PATH \
    ELAN_NO_OVERRIDE_NOTICE=1
RUN curl https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -sSf \
  | sh -s -- -y --default-toolchain none
COPY lean-toolchain lakefile.toml lake-manifest.json ./
RUN elan toolchain install "$(cat lean-toolchain)"
COPY Govuk ./Govuk
COPY GovukExample ./GovukExample
COPY GovukFrontendExample.lean Main.lean FixtureParity.lean ServiceTest.lean ./
RUN lake build govuk-example

FROM debian:bookworm-slim
WORKDIR /app
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates openssl \
  && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/.lake/build/bin/govuk-example /app/govuk-example
COPY --from=styles /build/node_modules/govuk-frontend ./node_modules/govuk-frontend
COPY --from=styles /build/dist ./dist
COPY package.json ./
COPY baseline ./baseline
ENV DEMOS_ENABLED=true \
    NODE_ENV=production \
    HOST=0.0.0.0
EXPOSE 8080
CMD ["/app/govuk-example"]
