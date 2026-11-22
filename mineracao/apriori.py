import argparse
import csv
from collections import defaultdict
from itertools import combinations


def ler_cestas(caminho, coluna):
    cestas = defaultdict(set)
    with open(caminho, newline="", encoding="utf-8") as f:
        for linha in csv.DictReader(f):
            cestas[linha["id_pedido"]].add(linha[coluna])
    return [frozenset(c) for c in cestas.values()]


def apriori(cestas, suporte_minimo, tamanho_maximo):
    total = len(cestas)
    contagem = defaultdict(int)
    for cesta in cestas:
        for item in cesta:
            contagem[frozenset([item])] += 1
    frequentes = {i: c / total for i, c in contagem.items() if c / total >= suporte_minimo}
    todos = dict(frequentes)
    atuais = list(frequentes)
    k = 2
    while atuais and k <= tamanho_maximo:
        candidatos = set()
        for a, b in combinations(atuais, 2):
            uniao = a | b
            if len(uniao) == k and all(frozenset(s) in frequentes_k_menos_1(todos, k - 1) for s in combinations(uniao, k - 1)):
                candidatos.add(uniao)
        contagem = defaultdict(int)
        for cesta in cestas:
            for cand in candidatos:
                if cand <= cesta:
                    contagem[cand] += 1
        atuais = [c for c, n in contagem.items() if n / total >= suporte_minimo]
        for c in atuais:
            todos[c] = contagem[c] / total
        k += 1
    return todos


def frequentes_k_menos_1(todos, tamanho):
    return {i for i in todos if len(i) == tamanho}


def gerar_regras(frequentes, confianca_minima):
    regras = []
    for itemset, suporte in frequentes.items():
        if len(itemset) < 2:
            continue
        for tam in range(1, len(itemset)):
            for antecedente in combinations(itemset, tam):
                ant = frozenset(antecedente)
                cons = itemset - ant
                confianca = suporte / frequentes[ant]
                if confianca >= confianca_minima:
                    lift = confianca / frequentes[cons]
                    regras.append((ant, cons, suporte, confianca, lift))
    regras.sort(key=lambda r: (-r[4], -r[3]))
    return regras


def main():
    ap = argparse.ArgumentParser(description="Regras de associacao (Apriori) sobre as cestas de pedidos do DW")
    ap.add_argument("--entrada", default="mineracao/cestas.csv")
    ap.add_argument("--item", choices=["categoria", "produto"], default="categoria")
    ap.add_argument("--suporte-minimo", type=float, default=0.02)
    ap.add_argument("--confianca-minima", type=float, default=0.25)
    ap.add_argument("--tamanho-maximo", type=int, default=3)
    ap.add_argument("--saida", default=None)
    ap.add_argument("--top", type=int, default=15)
    args = ap.parse_args()

    cestas = ler_cestas(args.entrada, args.item)
    unicas = sum(1 for c in cestas if len(c) == 1)
    print(f"Pedidos (cestas): {len(cestas)} | com 1 item distinto: {unicas} | com 2 ou mais: {len(cestas) - unicas}")
    print(f"Parametros: item={args.item} suporte_minimo={args.suporte_minimo} "
          f"confianca_minima={args.confianca_minima} tamanho_maximo={args.tamanho_maximo}")

    frequentes = apriori(cestas, args.suporte_minimo, args.tamanho_maximo)
    regras = gerar_regras(frequentes, args.confianca_minima)
    print(f"Itemsets frequentes: {len(frequentes)} | regras geradas: {len(regras)}\n")

    print(f"{'antecedente':<48} -> {'consequente':<28} {'suporte':>8} {'confianca':>10} {'lift':>7}")
    for ant, cons, sup, conf, lift in regras[:args.top]:
        print(f"{' + '.join(sorted(ant)):<48} -> {' + '.join(sorted(cons)):<28} {sup:8.4f} {conf:10.4f} {lift:7.2f}")

    if args.saida:
        with open(args.saida, "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(["antecedente", "consequente", "suporte", "confianca", "lift"])
            for ant, cons, sup, conf, lift in regras:
                w.writerow([" + ".join(sorted(ant)), " + ".join(sorted(cons)), f"{sup:.6f}", f"{conf:.6f}", f"{lift:.4f}"])
        print(f"\nRegras gravadas em {args.saida}")


if __name__ == "__main__":
    main()
