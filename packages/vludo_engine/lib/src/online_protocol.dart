/// Versão da conversa entre o app e o servidor online. O app informa a dele
/// ao conectar.
///
/// Os dois lados aplicam as mesmas regras em paralelo. Aumente este número
/// quando uma mudança fizer um app antigo se perder numa partida: uma regra
/// nova ou uma mensagem que mudou de formato. Mudanças só visuais não contam.
/// Para tornar obrigatória uma versão por outro motivo, veja
/// `VLUDO_MIN_BUILD` em server/README.md.
///
/// * 2: a partida segue até o 2º lugar, com capturas e perdas no estado.
const onlineProtocol = 2;

/// A partir de qual versão o app sabe jogar até o 2º lugar. Numa sala com
/// alguém mais antigo, a partida acaba no 1º, como era antes.
const secondPlaceProtocol = 2;

/// A versão mais antiga que o servidor aceita quando a configuração dele
/// (`VLUDO_MIN_PROTOCOL`, no fly.toml) não pede uma mais nova; quem está abaixo recebe o
/// aviso para atualizar o app. O 0 são os apps de antes desta checagem, que
/// ainda conversam bem com o servidor.
const minOnlineProtocol = 0;
