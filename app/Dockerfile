# Stage 1: Build
FROM gradle:8.10.2-jdk17-alpine AS build
WORKDIR /src
COPY build.gradle settings.gradle ./
COPY src ./src
RUN gradle bootJar --no-daemon -x test

# Stage 2: Runtime
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

RUN addgroup -S shop && adduser -S shop -G shop
COPY --from=build --chown=shop:shop /src/build/libs/shoplite.jar /app/shoplite.jar

ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

USER shop
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/shoplite.jar"]
