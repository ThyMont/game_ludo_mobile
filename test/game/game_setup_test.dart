import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/players.dart';
import 'package:test/test.dart';

const red = PlayerColor.red;
const green = PlayerColor.green;
const yellow = PlayerColor.yellow;
const blue = PlayerColor.blue;

void main() {
  test('o padrão é você contra três máquinas', () {
    const setup = LocalGameSetup.standard;
    expect(setup.isValid, isTrue);
    expect(setup.playerCount, 4);
    expect(setup.nameOf(red), 'Você');
    expect(setup.nameOf(green), 'Verde');
  });

  test('as setas passam por Pessoa, Máquina e Vazio e dão a volta', () {
    expect(SeatType.human.next, SeatType.bot);
    expect(SeatType.bot.next, SeatType.empty);
    expect(SeatType.empty.next, SeatType.human);
    expect(SeatType.human.previous, SeatType.empty);
  });

  test('precisa de pelo menos 2 lugares ocupados, de qualquer tipo', () {
    var setup = LocalGameSetup.standard
        .withSeat(green, SeatType.empty)
        .withSeat(yellow, SeatType.empty)
        .withSeat(blue, SeatType.empty);
    expect(setup.isValid, isFalse);
    expect(() => setup.buildPlayers(), throwsStateError);

    setup = setup.withSeat(blue, SeatType.bot);
    expect(setup.isValid, isTrue);

    // Duas máquinas e nenhuma pessoa também vale (só assistir).
    setup = setup.withSeat(red, SeatType.bot);
    expect(setup.isValid, isTrue);
    expect(setup.humanCount, 0);
  });

  test('com várias pessoas, cada uma leva o nome da cor', () {
    final setup = const LocalGameSetup({
      red: SeatType.human,
      green: SeatType.empty,
      yellow: SeatType.human,
      blue: SeatType.bot,
    });
    expect(setup.nameOf(red), 'Vermelho');
    expect(setup.nameOf(yellow), 'Amarelo');
    expect(setup.nameOf(blue), 'Azul');
  });

  test('cria os jogadores na ordem dos turnos, pulando lugares vazios', () {
    final players = const LocalGameSetup({
      red: SeatType.bot,
      green: SeatType.empty,
      yellow: SeatType.human,
      blue: SeatType.human,
    }).buildPlayers(botThinkTime: Duration.zero);
    expect([for (final p in players) p.color], [red, yellow, blue]);
    expect(players[0], isA<BotPlayer>());
    expect(players[1], isA<HumanPlayer>());
    expect(players[2], isA<HumanPlayer>());
  });
}
