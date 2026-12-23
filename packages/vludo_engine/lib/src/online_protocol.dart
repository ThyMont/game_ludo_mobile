/// Versão da conversa entre o app e o servidor online. O app informa a dele
/// ao conectar.
///
/// Os dois lados aplicam as mesmas regras em paralelo. Aumente este número
/// quando uma mudança fizer um app antigo se perder numa partida: uma regra
/// nova ou uma mensagem que mudou de formato. Mudanças só visuais não contam.
const onlineProtocol = 1;

/// A versão mais antiga que o servidor aceita; quem está abaixo recebe o
/// aviso para atualizar o app. O 0 são os apps de antes desta checagem, que
/// ainda conversam bem com o servidor.
const minOnlineProtocol = 0;
