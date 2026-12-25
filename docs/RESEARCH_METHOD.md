# Research method and source policy

## Evidence labels
- **Primary-source confirmed** — stated in original Radio magazine articles, original schematics, original IC datasheets, or contemporary technical books.
- **Cross-checked** — independently corroborated by at least two reliable sources.
- **To be verified** — plausible, but not yet reconciled with the original circuit or timing.

## Source hierarchy
1. Original Radio magazine articles and schematics (1986 onward).
2. Contemporary technical books, especially G. V. Zelenko, V. V. Panov, S. N. Popov, Домашний компьютер (Radio i Svyaz, 1989).
3. Original datasheets for KR580-family devices and Intel equivalents.
4. Maintained emulator source code and modern hardware recreations, used as cross-checks only.
5. Forum posts and secondary descriptions, used as leads, not as sole proof.

## Copyright and provenance
Do not commit scans, ROM dumps, font dumps, third-party RTL, PCB files or other copyrighted material unless its license or permission clearly allows redistribution. Link to the source and record author, publication, version, URL, retrieval date and applicable license. Independently authored explanatory text, block diagrams and RTL should be clearly distinguished from reproduced material.

## Known research references
- Zelenko, G. V.; Panov, V. V.; Popov, S. N. Домашний компьютер. Moscow: Радио и связь, 1989, 144 pages, ISBN 5-256-00312-7. Digitized book: https://www.computer-museum.ru/books/radio/mrb1139.pdf
- Original Radio magazine publication series: the 1986 design is cited in the 1989 book as Radio, 1986, issues 4–6. Article archive: https://articles.rk86.ru/
- Modern hardware recreation by Sergey Kiselev: https://github.com/skiselev/radio-86rk
- FPGA implementation lineage for research: https://github.com/andykarpov/radio-86rk-wxeda
- Sipeed Tang Nano 20K official board documentation: https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html

## Open verification items
- Reconcile chip designators and Soviet part-number variants in the book OCR, figure captions and original magazine schematic.
- Confirm all I/O register addresses from the original schematic and software, not only the coarse memory-region diagram.
- Confirm exact monitor ROM image provenance and checksum before using it.
- Confirm original character-generator ROM contents and whether alternative font variants existed.
- Confirm board revision and exact Tang Nano 20K pin constraints against the matching official schematic.
