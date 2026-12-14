# Use AWS Lambda Python 3.15 base image, pinned by digest (Dependabot keeps it current)
FROM public.ecr.aws/lambda/python:3.15-arm64@sha256:b87539c6d8015e7f6b9c3a43e36c472b41951f4859733c5bc31d534f855e10f1 AS runtime

# Set environment variables
ENV PYTHONUNBUFFERED=1 \
    PLAYWRIGHT_BROWSERS_PATH=/opt/playwright \
    PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH=/opt/playwright/chromium-*/chrome

# Install system dependencies for Chromium only
RUN microdnf install -y \
    --setopt=tsflags=nodocs \
    --setopt=keepcache=1 \
    # Core system libraries
    which \
    tar \
    findutils \
    nss \
    nss-util \
    nspr \
    # Needed by the Node.js driver bundled with Playwright
    libatomic \
    # Accessibility and input
    atk \
    at-spi2-atk \
    # X11 and graphics libraries (minimal set for headless)
    libX11 \
    libXcomposite \
    libXdamage \
    libXext \
    libXfixes \
    libXrandr \
    libxcb \
    libxkbcommon \
    # Graphics and rendering
    mesa-libgbm \
    libgbm \
    # Audio and printing (required by Chromium)
    alsa-lib \
    cups-libs \
    # Additional dependencies for browser stability
    pango \
    dbus \
    cairo \
    && microdnf clean all \
    && rm -rf /var/cache/microdnf

# Install runtime Python dependencies (test tools live in the "test" stage below)
COPY requirements.txt .
RUN python -m pip install --no-cache-dir --upgrade pip setuptools wheel && \
    python -m pip install --no-cache-dir -r requirements.txt && \
    rm -rf /root/.cache/pip

# Install Playwright browsers; readable and executable (not writable) by the
# non-root Lambda runtime user
RUN python -m playwright install chromium && \
    chmod -R a+rX,go-w /opt/playwright

# Set working directory
WORKDIR ${LAMBDA_TASK_ROOT}

# Remove the specific Lambda function and CMD
# Users of this base image should provide their own handler

# Test image: runtime plus pytest tooling. Not published; used by CI,
# docker-compose and the devcontainer.
FROM runtime AS test
COPY requirements-dev.txt .
RUN python -m pip install --no-cache-dir -r requirements-dev.txt
