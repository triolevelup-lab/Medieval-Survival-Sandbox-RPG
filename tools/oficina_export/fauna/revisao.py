"""Registra o parecer do agente chamado pela coordenação. Não avalia imagens."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
REGISTROS = ROOT / "equipe" / "revisoes_fauna"
MANIFESTO = Path(__file__).with_name("WILDLIFE_ASSET_MANIFEST.json")

# Um evento por rodada. Um parecer pertence à entrega mais recente da mesma ficha.
FLUXO = {
    "felipe": {"ENTREGAR_MODELO": "andre"},
    "andre": {"DEVOLVER_MODELO": "felipe", "APROVAR_MODELO": "mariana"},
    "mariana": {"ENTREGAR_ANIMACAO": "periquito", "REVER_MODELO": "felipe"},
    "periquito": {"DEVOLVER_ANIMACAO": "mariana", "APROVAR_ANIMACAO": "concluido",
                  "REVER_MODELO": "felipe"},
    "concluido": {},
}


def ficha(especie, filhote=False, raiz=REGISTROS):
    catalogo = json.loads(MANIFESTO.read_text(encoding="utf-8"))
    dados = next((d for d in catalogo if d["species_id"] == especie), None)
    if not dados or (filhote and not dados["juvenile_reference"]):
        raise ValueError("Espécie ou idade ausente do manifesto.")
    idade = "filhote" if filhote else "adulto"
    return raiz / especie / idade, dados["juvenile_reference" if filhote else "adult_reference"]


def aplicar(estado, evento):
    if evento["rodada"] != estado["rodada"]:
        raise ValueError("Rodada desatualizada. Consulte a ficha e confira a revisão.")
    if not isinstance(evento["nota"], str) or not evento["nota"].strip():
        raise ValueError("Registre as provas e a entrega ou o motivo do parecer.")
    agente, acao = evento["agente"], evento["acao"]
    vez = estado["proximo"]
    if agente == "coordenacao" and estado["modelo"] and acao == "REVER_MODELO":
        proximo = "felipe"
    elif agente == "coordenacao" and vez == "concluido" and acao == "REVER_ANIMACAO":
        proximo = "mariana"
    elif agente == vez and acao in FLUXO[vez]:
        proximo = FLUXO[vez][acao]
    else:
        raise ValueError(f"Ação recusada. Etapa atual de {vez}.")
    novo = dict(estado, proximo=proximo, rodada=estado["rodada"] + 1)
    if acao == "ENTREGAR_MODELO":
        novo["modelo"] = f"M{evento['rodada']}"
    if acao == "ENTREGAR_ANIMACAO":
        novo["animacao"] = f"A{evento['rodada']}"
    if proximo == "felipe":
        novo["modelo"] = None
    if proximo in ("felipe", "mariana"):
        novo["animacao"] = None
    return novo


def consultar(pasta):
    estado = dict(rodada=1, proximo="felipe", modelo=None, animacao=None)
    for arquivo in sorted(pasta.glob("*.json")):
        if arquivo.name != f"{estado['rodada']:08d}.json":
            raise ValueError("Histórico incompleto ou fora de ordem.")
        evento = json.loads(arquivo.read_text(encoding="utf-8"))
        estado = aplicar(estado, evento)
        estado["ultima_nota"] = evento["nota"]
    return estado


def registrar(pasta, evento):
    aplicar(consultar(pasta), evento)
    pasta.mkdir(parents=True, exist_ok=True)
    destino = pasta / f"{evento['rodada']:08d}.json"
    # Nunca sobrescrever a decisão de outra sessão.
    with destino.open("x", encoding="utf-8") as saida:
        saida.write(json.dumps(evento, ensure_ascii=False, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("especie", help="ID do manifesto, por exemplo horse")
    parser.add_argument("--filhote", action="store_true")
    parser.add_argument("--agente", choices=sorted((FLUXO.keys() - {"concluido"}) | {"coordenacao"}))
    parser.add_argument("--acao", choices=sorted({"REVER_ANIMACAO"}.union(*FLUXO.values())))
    parser.add_argument("--rodada", type=int, help="Número atual mostrado na consulta")
    parser.add_argument("--nota", help="Versão, provas inspecionadas, alterações ou parecer")
    args = parser.parse_args()
    evento = {k: getattr(args, k) for k in ("rodada", "agente", "acao", "nota")}
    try:
        pasta, referencia = ficha(args.especie, args.filhote)
        if any(v is not None for v in evento.values()):
            if None in evento.values():
                parser.error("Informe agente, ação, rodada e nota juntos.")
            registrar(pasta, evento)
        estado = consultar(pasta)
        print(json.dumps(dict(estado, ficha=str(pasta.relative_to(ROOT)), referencia=referencia,
                              acoes=list(FLUXO[estado["proximo"]])), ensure_ascii=False, indent=2))
    except (ValueError, KeyError, TypeError, OSError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
