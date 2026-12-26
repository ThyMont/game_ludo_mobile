# Imagem do servidor do modo online. O contexto do build é a raiz do
# projeto, porque o servidor usa o motor em packages/vludo_engine.
FROM dart:stable AS build

WORKDIR /src
COPY packages/vludo_engine/ packages/vludo_engine/
COPY server/pubspec.yaml server/pubspec.lock server/
WORKDIR /src/server
RUN dart pub get

COPY server/ .
RUN dart pub get --offline && dart compile exe bin/server.dart -o bin/server

# Imagem final mínima: só o executável, as bibliotecas do sistema que ele
# precisa, a página de teste e o app (build web feito antes do deploy com
# `flutter build web --release --base-href /app/ --no-web-resources-cdn`).
FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /src/server/bin/server /app/bin/server
COPY --from=build /src/server/web/ /app/web/
COPY build/web/ /app/web-app/
COPY landing/ /app/previa/animada/
COPY landing-simples/ /app/previa/simples/
ENV VLUDO_WEB=/app/web-app

EXPOSE 8080
CMD ["/app/bin/server"]
