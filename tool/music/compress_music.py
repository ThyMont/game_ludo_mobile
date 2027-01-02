"""Comprime as músicas em loop (WAV mono) para os formatos do jogo.

- <saída>/<estilo>.ogg (Android): Vorbis, com exatamente o mesmo número de
  amostras do WAV, então repete sem silêncio na emenda.
- <saída>/mp3/<estilo>.mp3 (navegador e iOS): MP3, que toca em qualquer
  Safari. O MP3 põe silêncio nas pontas, por isso o arquivo leva LEAD segundos
  do fim da música antes e do começo depois. O navegador repete só o trecho do
  meio (veja musicLoopLead e musicLoopSeconds em lib/audio/music.dart).

Precisa do ffmpeg. Rodar da raiz do projeto:
python3 tool/music/compress_music.py <pasta dos WAV> [pasta de saída]
"""
import glob
import os
import subprocess
import sys
import wave

LEAD = 0.2


def _encode(pcm, rate, args, path):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(rate), '-ac', '1', '-i', '-',
                    '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', *args, path],
                   input=pcm, check=True)


def compress(wav, out):
    name = os.path.splitext(os.path.basename(wav))[0]
    with wave.open(wav) as w:
        assert w.getnchannels() == 1 and w.getsampwidth() == 2, wav
        rate, frames = w.getframerate(), w.getnframes()
        pcm = w.readframes(frames)
    os.makedirs(f'{out}/mp3', exist_ok=True)
    _encode(pcm, rate, ['-c:a', 'libvorbis', '-q:a', '5'], f'{out}/{name}.ogg')
    lead = int(LEAD * rate) * 2
    _encode(pcm[-lead:] + pcm + pcm[:lead], rate, ['-c:a', 'libmp3lame', '-b:a', '64k'], f'{out}/mp3/{name}.mp3')
    print(f'{name}: {frames} amostras a {rate} Hz ({frames / rate:.3f} s)')


if __name__ == '__main__':
    target = sys.argv[2] if len(sys.argv) > 2 else 'assets/music'
    for path in sorted(glob.glob(f'{sys.argv[1]}/*.wav')):
        compress(path, target)
