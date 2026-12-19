# Python 3.14 satisfies the application's 3.13 requirement.
# The base image runs as UID 1001 in group 0. OpenShift replaces the UID and keeps group 0.
FROM registry.access.redhat.com/ubi9/python-314:1

COPY --chown=1001:0 requirements.txt .
RUN pip3 install --no-cache-dir -r requirements.txt

COPY --chown=1001:0 app.py .
COPY --chown=1001:0 static ./static
COPY --chown=1001:0 templates ./templates

USER 0
RUN mkdir -p /opt/app-root/src/data \
    && chown -R 1001:0 /opt/app-root \
    && chmod -R g=u /opt/app-root
USER 1001

ENV PORT=8080 \
    NORTHWATER_HOST=0.0.0.0 \
    NORTHWATER_DB=/opt/app-root/src/data/northwater.db \
    PYTHONDONTWRITEBYTECODE=1 \
    HOME=/tmp

EXPOSE 8080
CMD ["python3", "app.py"]
