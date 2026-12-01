# Backend WebFlux de UPSGlam. Primero se compila con Maven y luego se copia solo el .jar.
FROM eclipse-temurin:21-jdk AS compilar
WORKDIR /app
COPY .mvn .mvn
COPY mvnw pom.xml ./
RUN ./mvnw -q dependency:go-offline
COPY src src
RUN ./mvnw -q -DskipTests package

FROM eclipse-temurin:21-jre
RUN useradd --system --no-create-home upsglam
USER upsglam
WORKDIR /app
COPY --from=compilar /app/target/upsglam-backend-0.0.1-SNAPSHOT.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
