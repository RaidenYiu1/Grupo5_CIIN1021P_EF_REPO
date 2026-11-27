"""
ARCHIVO 04 (Big Data — Tema 7): Análisis Distribuido con Apache Spark (PySpark)
Cubre: RDDs, DataFrames, SparkSQL, Estadística Descriptiva, Benchmark de Escalabilidad (1k vs. 500k filas)
y Visualización con matplotlib. Compatible con Python local y Google Colab.
"""

import time
import random
import pandas as pd
import matplotlib.pyplot as plt
from pyspark.sql import SparkSession
from pyspark.sql import functions as F


def generar_dataset_sintetico(n_filas: int, seed: int = 42):
    """Genera un dataset sintético reproducible basado en el catálogo de PasteleriaDB."""
    rng = random.Random(seed)
    categorias = ["Torta", "Postre", "Cupcake", "Galleta", "Snack"]
    pesos_cat = [0.55, 0.18, 0.15, 0.07, 0.05]
    modelos = ["Spiderman", "Frozen", "Tres Leches", "Selva Negra", "Unicornio", "Corporativo", "Clásico"]
    zonas = ["Cajamarca Centro", "Baños del Inca", "Mollepampa", "San Sebastián", "Qhapaq Ñan"]

    datos = []
    for i in range(1, n_filas + 1):
        cat = rng.choices(categorias, weights=pesos_cat, k=1)[0]
        modelo = rng.choice(modelos)
        zona = rng.choice(zonas)
        if cat == "Torta":
            monto = round(rng.uniform(90.0, 220.0), 2)
            costo = round(monto * rng.uniform(0.38, 0.55), 2)
            lead = rng.randint(2, 5)
        else:
            monto = round(rng.uniform(10.0, 65.0), 2)
            costo = round(monto * rng.uniform(0.35, 0.50), 2)
            lead = rng.randint(1, 3)
        margen = round(monto - costo, 2)
        datos.append((i, cat, modelo, zona, monto, costo, margen, lead))
    return datos


def main():
    spark = (
        SparkSession.builder
        .appName("Pasteleria_CIIN1021P_BigData_EF")
        .master("local[*]")
        .getOrCreate()
    )
    spark.sparkContext.setLogLevel("ERROR")

    columnas = ["id_pedido", "categoria", "modelo", "zona", "monto_bruto", "costo_insumos", "margen_bruto", "dias_leadtime"]

    # ------------------------------------------------------------------
    # 1. COMPARATIVA DE TIEMPOS: 1,000 filas vs. 500,000 filas
    # ------------------------------------------------------------------
    print("Generando datasets sintéticos (1,000 y 500,000 registros)...")
    df_1k = spark.createDataFrame(generar_dataset_sintetico(1_000), columnas)
    df_500k = spark.createDataFrame(generar_dataset_sintetico(500_000), columnas).cache()
    df_500k.count()  # Materializa caché en RAM

    t0 = time.perf_counter()
    df_1k.groupBy("categoria").agg(F.sum("monto_bruto"), F.avg("margen_bruto")).collect()
    t_1k_ms = (time.perf_counter() - t0) * 1000.0

    t1 = time.perf_counter()
    res_df = (
        df_500k.groupBy("categoria")
        .agg(
            F.count("*").alias("total_pedidos"),
            F.round(F.sum("monto_bruto"), 2).alias("ventas_totales_soles"),
            F.round(F.sum("margen_bruto"), 2).alias("margen_total_soles"),
            F.round(F.avg("dias_leadtime"), 2).alias("leadtime_promedio_dias"),
        )
        .orderBy(F.desc("margen_total_soles"))
    )
    res_rows = res_df.collect()
    t_500k_ms = (time.perf_counter() - t1) * 1000.0

    print("\n=== [7.2-A] PROCESAMIENTO CON RDD (Conteo por categoría en 500,000 registros) ===")
    rdd_conteo = df_500k.rdd.map(lambda row: (row["categoria"], 1)).reduceByKey(lambda a, b: a + b).collect()
    for cat, cnt in sorted(rdd_conteo, key=lambda x: -x[1]):
        print(f"  {cat:<12}: {cnt:>8,} pedidos")

    print("\n=== [7.2-B] PROCESAMIENTO CON DATAFRAME (Agregación por categoría) ===")
    res_df.show(truncate=False)

    print("=== [7.2-C] PROCESAMIENTO CON SPARKSQL (Top zonas por margen bruto) ===")
    df_500k.createOrReplaceTempView("ventas_pasteleria")
    spark.sql("""
        SELECT
            zona,
            COUNT(*) AS pedidos,
            ROUND(SUM(monto_bruto), 2) AS ventas_soles,
            ROUND(SUM(margen_bruto), 2) AS margen_soles,
            ROUND(AVG(dias_leadtime), 2) AS leadtime_prom
        FROM ventas_pasteleria
        GROUP BY zona
        ORDER BY margen_soles DESC
    """).show(truncate=False)

    print("=== [7.3] ESTADÍSTICA DESCRIPTIVA SOBRE 500,000 REGISTROS ===")
    df_500k.select("monto_bruto", "margen_bruto", "dias_leadtime").describe().show()

    print("=== [BENCHMARK PYSPARK] ===")
    print(f"Agregación sobre   1,000 filas: {t_1k_ms:.2f} ms")
    print(f"Agregación sobre 500,000 filas: {t_500k_ms:.2f} ms")

    # ------------------------------------------------------------------
    # 2. EXPORTAR RESULTADO A CSV Y GRÁFICO MATPLOTLIB (Subtema 7.4)
    # ------------------------------------------------------------------
    pdf = pd.DataFrame([r.asDict() for r in res_rows])
    pdf.to_csv("resumen_pyspark_bi.csv", index=False, encoding="utf-8")

    plt.figure(figsize=(8, 4.8))
    colores = ["#7B2D43", "#C23B5E", "#D97757", "#E6A57E", "#9E9E9E"]
    bars = plt.bar(pdf["categoria"], pdf["margen_total_soles"] / 1_000_000, color=colores[:len(pdf)])
    plt.title("Margen Bruto Total por Categoría (500,000 pedidos en PySpark)", fontsize=12, fontweight="bold")
    plt.ylabel("Margen Bruto (Millones de S/)")
    plt.xlabel("Categoría de Producto")
    plt.grid(axis="y", linestyle="--", alpha=0.4)
    for b in bars:
        h = b.get_height()
        plt.text(b.get_x() + b.get_width() / 2, h + 0.15, f"S/ {h:.2f}M", ha="center", va="bottom", fontsize=9)
    plt.tight_layout()
    plt.savefig("grafico_pyspark_margen.png", dpi=150)
    print("Archivos exportados: resumen_pyspark_bi.csv y grafico_pyspark_margen.png")

    spark.stop()


if __name__ == "__main__":
    main()
