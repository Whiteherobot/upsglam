# Backend WebFlux de UPSGlam. Primero se compila con Maven y luego se copia solo el .jar.
FROM eclipse-temurin:21-jdk AS compilar
WORKDIR /app
COPY .mvn .mvn
COPY mvnw pom.xml ./
RUN ./mvnw -q dependency:go-offline
COPY src src
RUN ./mvnw -q -DskipTests package

FROM eclipse-temurin:21-jre
# curl solo para el healthcheck
RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/* \
    && useradd --system --no-create-home upsglam
USER upsglam
WORKDIR /app
COPY --from=compilar /app/target/upsglam-backend-0.0.1-SNAPSHOT.jar app.jar
EXPOSE 8080
# /api/salud responde 503 si falla el GPU o la base de datos: así Docker lo marca como no saludable.
HEALTHCHECK --interval=15s --timeout=5s --start-period=40s \
    CMD curl -fs http://localhost:8080/api/salud || exit 1
ENTRYPOINT ["java", "-jar", "app.jar"]
