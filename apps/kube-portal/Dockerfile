FROM golang:1.22-alpine AS build
WORKDIR /src
COPY go.mod ./
COPY *.go ./
RUN CGO_ENABLED=0 go build -o /kube-portal .

FROM alpine:3.20
RUN adduser -D -H -u 65532 portal
WORKDIR /app
COPY --from=build /kube-portal /app/kube-portal
COPY sample-logs /app/sample-logs
USER 65532
ENV LISTEN_ADDR=:8080
ENV LOG_DIR=/app/sample-logs
EXPOSE 8080
ENTRYPOINT ["/app/kube-portal"]
