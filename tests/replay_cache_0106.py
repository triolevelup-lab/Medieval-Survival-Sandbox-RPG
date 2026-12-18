"""Simulação de acessos por chunk concluído. Não estima RAM nem acessos físicos."""
from collections import OrderedDict
import json
import sys

for log in sys.argv[1:]:
    with open(log) as f:
        trace = next(json.loads(line[6:]) for line in f if line.startswith("TRACE "))
    # Acrescentar uma volta curta em ordem inversa para medir retorno recente.
    for route in (trace, trace + trace[-80:][::-1]):
        for limit in (24, 48, 96):
            for mode in ("purge", "lru"):
                data = OrderedDict()
                misses = 0
                for key in route:
                    if key in data:
                        data.move_to_end(key)
                    else:
                        misses += 1
                        if len(data) == limit:
                            if mode == "purge":
                                data.clear()
                            else:
                                data.popitem(last=False)
                        data[key] = True
                print(len(route), limit, mode, misses, len(data))

