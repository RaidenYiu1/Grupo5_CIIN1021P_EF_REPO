"""
ARCHIVO 01 (Python): Benchmark Real de Rendimiento — SP en SQL Server vs. Lógica en Capa de Aplicación
Resuelve la observación del Criterio 3 de la rúbrica: medir realmente ambos enfoques en el entorno del equipo.
"""

import csv
import statistics
import time
import pyodbc

# Ajustar según tu instancia local de SQL Server (ej. "localhost", "localhost\SQLEXPRESS", ".\SQLEXPRESS")
SQL_SERVER = "localhost"
DATABASE = "PasteleriaDB"
ITERACIONES = 30


def get_connection():
    drivers = [d for d in pyodbc.drivers() if "SQL Server" in d]
    driver = "ODBC Driver 17 for SQL Server"
    for preferred in ["ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"]:
        if preferred in drivers:
            driver = preferred
            break
    conn_str = (
        f"DRIVER={{{driver}}};"
        f"SERVER={SQL_SERVER};"
        f"DATABASE={DATABASE};"
        f"Trusted_Connection=yes;"
        f"TrustServerCertificate=yes;"
    )
    return pyodbc.connect(conn_str, autocommit=False)


def medir_logica_en_bd(conn):
    """Enfoque 1: 1 solo round-trip invocando usp_RegistrarPedidoPersonalizado (se revierte para no alterar datos)."""
    tiempos_ms = []
    cur = conn.cursor()
    for i in range(ITERACIONES):
        t0 = time.perf_counter()
        cur.execute(
            """
            BEGIN TRAN BenchSP;
            EXEC dbo.usp_RegistrarPedidoPersonalizado
                @Id_cliente = 1,
                @Fecha_pedido = '2026-11-27',
                @Fecha_entrega = '2026-11-30',
                @Modelo_torta = 'Benchmark SP',
                @Nombre_personalizado = 'Test',
                @Peso = 2.0,
                @Adelanto = 50.0,
                @Precio_pedido = 120.0,
                @Id_producto = 1,
                @Cantidad = 1;
            ROLLBACK TRAN BenchSP;
            """
        )
        conn.commit()
        t1 = time.perf_counter()
        tiempos_ms.append((t1 - t0) * 1000.0)
    return tiempos_ms


def medir_logica_en_aplicacion(conn):
    """Enfoque 2: Múltiples round-trips desde capa de aplicación Python (validación + inserción + verificación stock)."""
    tiempos_ms = []
    cur = conn.cursor()
    for i in range(ITERACIONES):
        t0 = time.perf_counter()
        # Round-trip 1: validar cliente
        cur.execute("SELECT 1 FROM dbo.Cliente WHERE Id_cliente = ?", (1,))
        _ = cur.fetchone()

        # Round-trip 2: consultar precio catálogo
        cur.execute("SELECT Precio FROM dbo.Producto WHERE Id_producto = ?", (1,))
        precio_cat = cur.fetchone()[0]

        # Round-trip 3: insertar cabecera Pedido
        cur.execute(
            """
            INSERT INTO dbo.Pedido (
                Fecha_pedido, Fecha_entrega, Modelo_torta, Nombre_personalizado,
                Peso, Adelanto, Estado, Precio_pedido, Id_cliente
            )
            OUTPUT INSERTED.Id_pedido
            VALUES ('2026-11-27', '2026-11-30', 'Benchmark App', 'Test', 2.0, 50.0, 'Pendiente', 120.0, 1)
            """
        )
        nuevo_id = cur.fetchone()[0]

        # Round-trip 4: insertar DetallePedido
        cur.execute(
            "INSERT INTO dbo.DetallePedido (Id_pedido, Id_producto, Cantidad, Precio_unitario) VALUES (?, ?, ?, ?)",
            (nuevo_id, 1, 1, precio_cat),
        )

        # Round-trip 5: verificar stock por receta
        cur.execute(
            """
            SELECT COUNT(*)
            FROM dbo.RecetaProducto rp
            INNER JOIN dbo.Ingrediente i ON rp.Id_ingrediente = i.Id_ingrediente
            WHERE rp.Id_producto = ? AND i.Stock_actual < rp.Cantidad * ?
            """,
            (1, 1),
        )
        faltantes = cur.fetchone()[0]

        # Round-trip 6: descontar stock si hay disponible
        if faltantes == 0:
            cur.execute(
                """
                UPDATE i
                SET i.Stock_actual = i.Stock_actual - rp.Cantidad
                FROM dbo.Ingrediente i
                INNER JOIN dbo.RecetaProducto rp ON i.Id_ingrediente = rp.Id_ingrediente
                WHERE rp.Id_producto = ?
                """,
                (1,),
            )

        conn.rollback()
        t1 = time.perf_counter()
        tiempos_ms.append((t1 - t0) * 1000.0)
    return tiempos_ms


def main():
    print(f"Conectando a SQL Server ({SQL_SERVER} / {DATABASE})...")
    conn = get_connection()
    try:
        # Calentamiento (warm-up)
        medir_logica_en_bd(conn)
        sp_times = medir_logica_en_bd(conn)
        app_times = medir_logica_en_aplicacion(conn)

        sp_avg = statistics.mean(sp_times)
        app_avg = statistics.mean(app_times)
        sp_med = statistics.median(sp_times)
        app_med = statistics.median(app_times)
        mejora_pct = ((app_avg - sp_avg) / app_avg) * 100.0 if app_avg > 0 else 0.0

        print("\n=== RESULTADOS REALES DEL BENCHMARK (n =", ITERACIONES, "iteraciones) ===")
        print(f"Enfoque 1 — Lógica en BD (SP + Triggers):   Promedio = {sp_avg:.2f} ms | Mediana = {sp_med:.2f} ms")
        print(f"Enfoque 2 — Capa de Aplicación (6 viajes):  Promedio = {app_avg:.2f} ms | Mediana = {app_med:.2f} ms")
        print(f"Reducción de latencia medida:               {mejora_pct:.1f}%")

        with open("resultados_benchmark_sp_vs_app.csv", "w", newline="", encoding="utf-8") as f:
            writer = csv.writer(f)
            writer.writerow(["Iteracion", "SP_en_BD_ms", "Capa_Aplicacion_ms"])
            for idx, (s, a) in enumerate(zip(sp_times, app_times), start=1):
                writer.writerow([idx, f"{s:.4f}", f"{a:.4f}"])
        print("Archivo exportado: resultados_benchmark_sp_vs_app.csv")
    finally:
        conn.close()


if __name__ == "__main__":
    main()
