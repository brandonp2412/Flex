import re
from pathlib import Path
from urllib.request import Request, urlopen

PROFILE = "https://github.com/sponsors/brandonp2412"
MARKER = "<!-- sponsors -->"


def render(page):
    names = []
    for block in re.findall(r"<remote-pagination>.*?</remote-pagination>", page, re.S):
        if 'data-target="remote-pagination.list"' not in block:
            continue
        if 'id="anonymous-sponsor-tooltip-avatar-' not in block and 'data-hovercard-type=' not in block:
            continue
        if re.search(r'data-pagination-src="[^"]+"', block):
            raise ValueError("Sponsor list is paginated; refusing incomplete update")
        names.extend(re.findall(r'alt="@([A-Za-z0-9-]+)"', block))
    headings = re.findall(r'(?:Current|Past) sponsors\s*<span[^>]*>(\d+)</span>', page)
    if len(headings) != 2:
        raise ValueError("Could not verify both sponsor lists")
    blocks = re.findall(r"<remote-pagination>.*?</remote-pagination>", page, re.S)
    if len(blocks) != 2:
        raise ValueError("Unexpected sponsor list structure")
    for count, block in zip(headings, blocks):
        public = re.findall(r'alt="@([A-Za-z0-9-]+)"', block)
        private = block.count('aria-label="Private Sponsor"')
        if len(public) + private != int(count):
            raise ValueError("Sponsor count mismatch; refusing incomplete update")
    names = list(dict.fromkeys(names))
    avatars = " ".join(f'<a href="https://github.com/{n}"><img src="https://github.com/{n}.png?size=100" width="48" height="48" alt="@{n}" /></a>' for n in names)
    return avatars or f"[Become a sponsor]({PROFILE})"


def main():
    request = Request(PROFILE, headers={"User-Agent": "Mozilla/5.0"})
    with urlopen(request, timeout=30) as response:
        content = render(response.read().decode())
    readme = Path("README.md")
    original = readme.read_text()
    if original.count(MARKER) != 2:
        raise ValueError("Expected exactly two sponsor markers")
    before, _, after = original.split(MARKER)
    readme.write_text(f"{before}{MARKER}\n{content}\n{MARKER}{after}")


if __name__ == "__main__":
    main()
