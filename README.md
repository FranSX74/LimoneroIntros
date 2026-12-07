# LimoneroIntros

Salvapantallas / intro para MSX en **screen 3** (estilo ttfx de Omarchy), como ROM de 16 KB para MSX1 o superior.

- Texto personalizable: línea 1 amarilla (≤8 car.), línea 2 blanca (≤16 car.).
- Fuentes propias: amarilla 7 px de alto, blanca 3×5.
- Ensamblado con [N80](https://github.com/Konamiman/Nestor80) (`tools/n80/N80`, no incluido: descarga la release autocontenida).

## Uso

    ./build.sh "LIMONERO|PRODUCTIONS"     # genera build/saver.rom
    python3 patch_text.py ROM "L1|L2"     # cambia el texto de una ROM ya hecha

`dist/LIMONERO_PRODUCTIONS.rom` es la ROM lista para usar. Cualquier tecla sale.

## Versión «limonero» (árbol + logo)

`./build_tree.sh` → `build/tree.rom` (`dist/LIMONERO_ARBOL.rom` ya compilada). A la izquierda un limonero (el dibujo es `tree_sheet.png`, 64×48 píxeles reales; `src/gen_tree.py` lo convierte en `src/tree.inc`; el limón más bajo es el que cae) y a la derecha, abajo, el logo. Secuencia: el árbol sale de izquierda a derecha → el logo se imprime en blanco, fila a fila (máquina de escribir) → cae un limón sobre «LIMONERO» y la palabra se pinta de amarillo desde el impacto (después «PRODUCTIONS» en color 5) → destellos → todo se borra de derecha a izquierda y se repite.

## Versión «limonero 2» (dos limones, dos tonos)

`./build_tree2.sh` → `build/tree2.rom` (`dist/LIMONERO_ARBOL2.rom` ya compilada). Dibujo en `tree2_sheet.png` (como la otra hoja, más el amarillo claro 11 = (230,206,128)). Cae primero el limón más bajo (color 11) y pinta LIMONERO de su color; justo después cae el segundo más bajo (color 10) y lo repinta con el color 10 definitivo. La versión anterior queda en la etiqueta `arbol-v1`.

## Versión «naves» (limones que disparan)

`./build_ships.sh ["LINEA1|LINEA2"]` → `build/ships.rom` (`dist/LIMONERO_NAVES.rom` ya compilada). Inspirada en el efecto *orbittingvolley* de ttfx. Cuatro naves limón (cuerpo de 3×3 y una punta delante y otra detrás) entran por las cuatro esquinas, giran alrededor del logo y lo construyen con ráfagas de disparos al azar → las naves salen por las esquinas mientras «PRODUCTIONS» aparece debajo → destellos → disolución y se repite. `src/gen_ships.py` precalcula trayectorias y disparos en `src/ships.inc`; el código Z80 está en `src/ships.asm`.
