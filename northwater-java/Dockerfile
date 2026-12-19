FROM registry.access.redhat.com/ubi9/openjdk-25:1.24 AS build

USER 0
WORKDIR /tmp/src
COPY pom.xml .
COPY config ./config
COPY src ./src
RUN mvn -B -DskipTests package \
    && cp target/northwater-1.0.0.jar /tmp/northwater.jar

FROM registry.access.redhat.com/ubi9/openjdk-25-runtime:1.24

USER 0
COPY --from=build --chown=185:0 /tmp/northwater.jar /deployments/northwater.jar
RUN mkdir -p /deployments/data \
    && chown -R 185:0 /deployments \
    && chmod -R g=u /deployments
USER 185

# run-java.sh reads JAVA_APP_JAR and JAVA_OPTS_APPEND. Do not set JAVA_OPTS here:
# that variable replaces the image defaults, including the container memory limit.
ENV JAVA_APP_JAR=/deployments/northwater.jar \
    JAVA_OPTS_APPEND="--enable-native-access=ALL-UNNAMED" \
    NORTHWATER_HOST=0.0.0.0 \
    NORTHWATER_DB=/deployments/data/northwater.db \
    PORT=8080

EXPOSE 8080
