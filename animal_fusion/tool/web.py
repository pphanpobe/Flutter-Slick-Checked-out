"""Builds the browser version into build/web, ready to be put on a page.

    python3 tool/web.py [--out DIR]

A page on Claude can have 512 files of a few common types, not the seven
thousand pictures of the game. So the pictures become frames of animated WebP
files, just as they are: `packs/index.txt` tells where in which file the data of
each one is. The maps become text and the songs mp3.
"""
import argparse
import base64
import pathlib
import shutil
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
PACK = 480_000  # bytes, about thirty pictures: quick to load for one of them, and few enough files


def chunk(name, data):
    return name + len(data).to_bytes(4, 'little') + data + b'\0' * (len(data) % 2)


# Pictures are SIDE pixels wide and high, and so is each frame.
SIDE = 320
CANVAS = (SIDE - 1).to_bytes(3, 'little') * 2
HEAD = chunk(b'VP8X', bytes([0x12, 0, 0, 0]) + CANVAS) + chunk(b'ANIM', bytes(6))
STILL = chunk(b'VP8X', bytes([0x10, 0, 0, 0]) + CANVAS)


def pack(pictures, to):
    to.mkdir()
    index, frames, count = [], bytearray(HEAD), 0

    def close():
        (to / f'{count}.webp').write_bytes(chunk(b'RIFF', b'WEBP' + frames))

    # Animals first, since they are seen first; then hybrids of the same shape
    # together, since they are often seen together.
    for path in sorted(pictures.glob('*.webp'), key=lambda p: ('_' in p.stem, p.stem)):
        head, picture = path.read_bytes()[12:].split(STILL, 1)
        assert not head and picture.startswith(b'ALPH'), path
        if len(frames) + len(picture) > PACK:
            close()
            frames, count = bytearray(HEAD), count + 1
        place = bytes(6) + CANVAS + (500).to_bytes(3, 'little') + b'\3'
        # After RIFF, the size, WEBP, the frames so far, ANMF, its size and place.
        index.append(f'{path.stem} {count} {12 + len(frames) + 8 + len(place)} {len(picture)}\n')
        frames += chunk(b'ANMF', place + picture)
    close()
    (to / 'index.txt').write_text(''.join(index))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--out', type=pathlib.Path, default=ROOT / 'build' / 'web')
    out = parser.parse_args().out.resolve()
    subprocess.run(['flutter', 'build', 'web', '--release', '--no-pub', '--csp', '--no-web-resources-cdn', '--no-source-maps',
                    '-o', str(out)], cwd=ROOT, check=True)
    assets = out / 'assets' / 'assets'
    shutil.rmtree(assets / 'packs', ignore_errors=True)
    pack(assets / 'animals', assets / 'packs')
    shutil.rmtree(assets / 'animals')
    for song in (assets / 'music').glob('*.ogg'):
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', song, '-b:a', '128k', song.with_suffix('.mp3')], check=True)
        song.unlink()
    for world in (assets / 'world').glob('*.rle'):
        world.with_suffix('.txt').write_bytes(base64.b64encode(world.read_bytes()))
        world.unlink()
    # Only what the page loads.
    for extra in [*out.rglob('*.symbols'), *(out / 'canvaskit').glob('*skwasm*'), *(out / 'canvaskit').glob('wimp*'),
                  *out.rglob('*.frag'), out / 'assets' / 'AssetManifest.bin',
                  out / 'canvaskit' / 'webparagraph', out / 'flutter_service_worker.js', out / '.last_build_id',
                  out / 'flutter.js.map']:
        if extra.is_dir():
            shutil.rmtree(extra)
        else:
            extra.unlink(missing_ok=True)
    files = [p for p in out.rglob('*') if p.is_file()]
    print(f'{len(files)} files, {sum(p.stat().st_size for p in files) / 2**20:.0f} MiB in {out}')


if __name__ == '__main__':
    main()
