# Dolce Gelato: Angular + Spring Boot en una sola imagen (igual que el laboratorio de la semana 15).
# Render construye todo desde el código fuente: no se sube ningún JAR a GitHub.

# 1. Compilar Angular
FROM node:22-bookworm-slim AS frontend-build
WORKDIR /app
COPY frontend/package*.json ./
RUN npm ci
COPY frontend/ ./
RUN npx ng build --configuration production

# 2. Compilar Spring Boot con Angular dentro de static/
FROM maven:3.9-eclipse-temurin-21 AS backend-build
WORKDIR /app
COPY backend/ ./
COPY --from=frontend-build /app/dist/frontend/browser/ src/main/resources/static/
RUN mvn -B -DskipTests clean package

# 3. Imagen final: solo el JRE y el JAR
FROM eclipse-temurin:21-jre
WORKDIR /app
# Hora de Lima también para el JVM (las reglas de horario ya usan America/Lima en el código)
ENV TZ=America/Lima
COPY --from=backend-build /app/target/backend-0.0.1-SNAPSHOT.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=55.0", "-Duser.timezone=America/Lima", "-jar", "app.jar"]
