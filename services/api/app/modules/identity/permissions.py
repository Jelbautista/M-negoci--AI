"""Evaluación de permisos por rol (MODULE_SPECS §0). Puro: sin I/O."""

from collections.abc import Iterable


def has_permission(granted: Iterable[str], needed: str) -> bool:
    """``'*'`` concede todo; ``'sales.*'`` concede ``'sales.create'``; si no, coincidencia exacta."""
    for perm in granted:
        if perm == "*" or perm == needed:
            return True
        if perm.endswith(".*") and needed.startswith(perm[:-1]):
            return True
    return False
