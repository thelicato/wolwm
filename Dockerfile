FROM python:3.11.18-slim-trixie AS base

RUN apt-get update && \
    apt-get upgrade -y --no-install-recommends && \
    rm -rf /var/lib/apt/lists/*

# Build tooling is installed in isolation from the pins in pyproject.toml.
RUN python -m pip install --no-cache-dir --upgrade pip && \
    python -m pip uninstall -y setuptools && \
    rm -rf /usr/local/lib/python3.11/ensurepip

#################################################################
# Step 1: Build the Python package                               #
#################################################################
FROM base AS builder
WORKDIR /usr/src/app
COPY ./pyproject.toml ./uv.lock ./LICENSE ./README.md ./
COPY ./wolwm ./wolwm

RUN python -m pip install --no-cache-dir uv
RUN uv build --wheel --out-dir /tmp/wolwm-dist --clear && \
    uv export --quiet --locked --no-dev --no-emit-project --format requirements.txt \
      --output-file /tmp/wolwm-dist/requirements.txt

#################################################################
# Step 2: Install the application                               #
#################################################################
FROM base

# Copy assets
COPY --from=builder /tmp/wolwm-dist /tmp/wolwm-dist

RUN python -m pip install --no-cache-dir --require-hashes -r /tmp/wolwm-dist/requirements.txt && \
    python -m pip install --no-cache-dir --no-deps /tmp/wolwm-dist/*.whl && \
    python -m pip check && \
    python -m pip uninstall -y pip && \
    rm -rf /tmp/wolwm-dist

ENTRYPOINT ["wolwm"]
