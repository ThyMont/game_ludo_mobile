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
# precisa e a página de teste.
FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /src/server/bin/server /app/bin/server
COPY --from=build /src/server/web/ /app/web/

EXPOSE 8080
CMD ["/app/bin/server"]
