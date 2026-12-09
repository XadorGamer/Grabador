import 'package:flutter_test/flutter_test.dart';
import 'package:notelia_ai/features/transcription/engine.dart';

void main() {
  test('collapseRepetitions removes whisper loops', () {
    final t = collapseRepetitions(
        'el envío de la industria de la industria de la industria de la industria final');
    expect(t, 'el envío de la industria final');
  });
  test('collapseRepetitions keeps normal text', () {
    const t = 'Hoy vamos a revisar el presupuesto y después el calendario del proyecto';
    expect(collapseRepetitions(t), t);
  });
  test('hallucination filter', () {
    expect(isLikelyHallucination('Thanks for watching!'), isFalse);
    expect(isLikelyHallucination('thanks for watching'), isTrue);
    expect(isLikelyHallucination(' ... '), isTrue);
    expect(isLikelyHallucination('Hola equipo'), isFalse);
  });
}
