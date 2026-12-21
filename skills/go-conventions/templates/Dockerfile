# Pin both images to the latest stable versions.
FROM golang:X.Y.Z-alpine AS build

WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/app .

FROM alpine:X.Y.Z

# bind-tools provides nslookup and dig.
RUN apk add --no-cache bind-tools ca-certificates curl tzdata \
	&& adduser -D -H app

COPY --from=build /out/app /usr/local/bin/app

USER app

# Exec form, so the app receives SIGTERM and can shut down gracefully.
ENTRYPOINT ["app"]
