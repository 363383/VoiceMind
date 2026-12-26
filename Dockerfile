# syntax=docker/dockerfile:1

FROM maven:3.9-eclipse-temurin-21-jammy AS build

WORKDIR /workspace
COPY . .
RUN --mount=type=cache,target=/root/.m2 \
    mvn --batch-mode --no-transfer-progress \
        -pl voicemind-app -am package -DskipTests

FROM eclipse-temurin:21-jre-jammy

ARG APP_USER=voicemind
ARG APP_UID=10001
ARG APP_GID=10001

RUN groupadd --gid "${APP_GID}" "${APP_USER}" \
    && useradd --uid "${APP_UID}" --gid "${APP_GID}" \
        --no-create-home --shell /usr/sbin/nologin "${APP_USER}" \
    && mkdir -p /app \
    && chown -R "${APP_USER}:${APP_USER}" /app

WORKDIR /app
COPY --from=build --chown=${APP_USER}:${APP_USER} \
    /workspace/voicemind-app/target/voicemind-app-*.jar \
    /app/voicemind-app.jar

USER ${APP_USER}

EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-jar", "/app/voicemind-app.jar"]
