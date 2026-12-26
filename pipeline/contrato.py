"""Constantes de CONTRATO.md. Si cambian aquí, cambian allá en el mismo PR."""
import math

EPSG = 32614
E0 = 718000.0
N0 = 2160500.0
H0 = 1400.0
LADO = 500


def bloque_de(este, norte):
    return math.floor((este - E0) / LADO), math.floor((norte - N0) / LADO)


def esquina(i, j):
    """Esquina suroeste del bloque en UTM."""
    return E0 + i * LADO, N0 + j * LADO


def nombre_bloque(i, j):
    return f"b_{i}_{j}"
