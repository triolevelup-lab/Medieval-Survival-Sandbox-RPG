"""Testes do fluxo de trabalho em pasta temporária. Nenhum parecer sobre arte real."""
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "oficina_export" / "fauna"))
import revisao


class Revisao(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.raiz = Path(temp.name)
        self.pasta, _ = revisao.ficha("horse", raiz=self.raiz)

    def evento(self, agente, acao, rodada=None, nota="Ensaio em pasta temporária"):
        if rodada is None:
            rodada = revisao.consultar(self.pasta)["rodada"]
        revisao.registrar(self.pasta, dict(rodada=rodada, agente=agente, acao=acao, nota=nota))
        return revisao.consultar(self.pasta)

    def modelo(self):
        self.evento("felipe", "ENTREGAR_MODELO")
        return self.evento("andre", "APROVAR_MODELO")

    def test_devolucoes_sem_limite_fixo(self):
        for _ in range(5):
            self.evento("felipe", "ENTREGAR_MODELO")
            self.assertEqual(self.evento("andre", "DEVOLVER_MODELO")["proximo"], "felipe")
        self.assertEqual(self.modelo()["proximo"], "mariana")
        for _ in range(5):
            self.evento("mariana", "ENTREGAR_ANIMACAO")
            self.assertEqual(self.evento("periquito", "DEVOLVER_ANIMACAO")["proximo"], "mariana")
        self.evento("mariana", "ENTREGAR_ANIMACAO")
        estado = self.evento("periquito", "APROVAR_ANIMACAO")
        self.assertEqual((estado["modelo"], estado["animacao"], estado["proximo"]),
                         ("M11", "A23", "concluido"))
        self.assertEqual(len(list(self.pasta.glob("*.json"))), 24)

    def test_sem_atalho_ou_autoaprovacao(self):
        with self.assertRaises(ValueError):
            self.evento("mariana", "ENTREGAR_ANIMACAO")
        self.evento("felipe", "ENTREGAR_MODELO")
        for agente in ("felipe", "coordenacao"):
            with self.assertRaises(ValueError):
                self.evento(agente, "APROVAR_MODELO")
        self.evento("andre", "APROVAR_MODELO")
        self.evento("mariana", "ENTREGAR_ANIMACAO")
        with self.assertRaises(ValueError):
            self.evento("mariana", "APROVAR_ANIMACAO")

    def test_recusa_parecer_antigo_ou_vazio(self):
        self.evento("felipe", "ENTREGAR_MODELO")
        self.evento("andre", "DEVOLVER_MODELO")
        self.evento("felipe", "ENTREGAR_MODELO")
        with self.assertRaises(ValueError):
            self.evento("andre", "APROVAR_MODELO", rodada=2)
        with self.assertRaises(ValueError):
            self.evento("andre", "APROVAR_MODELO", nota="  ")
        self.assertEqual(revisao.consultar(self.pasta)["rodada"], 4)

    def test_falha_estrutural_volta_ao_modelo(self):
        self.modelo()
        self.evento("mariana", "ENTREGAR_ANIMACAO")
        estado = self.evento("periquito", "REVER_MODELO")
        self.assertEqual(estado["proximo"], "felipe")
        self.assertIsNone(estado["modelo"])
        self.assertIsNone(estado["animacao"])
        with self.assertRaises(ValueError):
            self.evento("mariana", "ENTREGAR_ANIMACAO")
        self.modelo()
        self.assertEqual(self.evento("mariana", "REVER_MODELO")["proximo"], "felipe")

    def test_reabrir_sem_reusar_parecer_invalido(self):
        self.modelo()
        self.evento("mariana", "ENTREGAR_ANIMACAO")
        self.evento("periquito", "APROVAR_ANIMACAO")
        estado = self.evento("coordenacao", "REVER_ANIMACAO")
        self.assertEqual(estado["modelo"], "M1")
        self.assertIsNone(estado["animacao"])
        self.assertIsNone(self.evento("coordenacao", "REVER_MODELO")["modelo"])

    def test_fichas_separadas_para_todo_o_catalogo(self):
        self.modelo()
        manifest = json.loads(revisao.MANIFESTO.read_text())
        fichas = set()
        for animal in manifest:
            for jovem in [False, True]:
                args = animal["species_id"], jovem, self.raiz
                if jovem and animal["category"] != "animal":
                    with self.assertRaises(ValueError):
                        revisao.ficha(*args)
                    continue
                pasta, imagem = revisao.ficha(*args)
                fichas.add(pasta)
                self.assertTrue(imagem)
                if pasta != self.pasta:
                    self.assertEqual(revisao.consultar(pasta)["proximo"], "felipe")
                    self.assertFalse(pasta.exists())
        self.assertEqual(len(fichas), 90)

    def test_historico_incompleto_bloqueia(self):
        self.pasta.mkdir(parents=True)
        (self.pasta / "00000002.json").write_text("{}")
        with self.assertRaises(ValueError):
            revisao.consultar(self.pasta)


if __name__ == "__main__":
    unittest.main()
