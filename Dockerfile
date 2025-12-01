# Multi-stage build for security and efficiency
FROM maven:3.9.11-eclipse-temurin-25 AS build

WORKDIR /app

# Copy pom.xml first for better layer caching
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Copy source code and build
COPY src ./src
RUN mvn clean package -DskipTests

# --- Runtime stage ---
FROM amazoncorretto:25-al2023-headless

WORKDIR /app

# Create non-root user for security (Amazon Linux uses different commands)
RUN groupadd -r appgroup && useradd -r -g appgroup appuser

# Copy built artifact
COPY --from=build /app/target/*.war app.war

# Change ownership to non-root user
RUN chown -R appuser:appgroup /app

USER appuser

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.war"]
