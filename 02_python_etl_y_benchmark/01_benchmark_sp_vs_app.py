import csv
import statistics
import time
import pyodbc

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
        f"DRIVER={{{driver}}};SERVER={SQL_SERVER};DATABASE={DATABASE};"
        f"Trusted_Connection=yes;TrustServerCertificate=yes;"
    )
    return pyodbc.connect(conn_str, autocommit=False)

def medir_logica_en_bd(conn):
    tiempos_ms = []
    cur = conn.cursor()
    for _ in range(ITERACIONES):
        t0 = time.perf_counter()
        cur.execute(
            """
            EXEC dbo.usp_RegistrarPedidoPersonalizado
                @Id_cliente = 1, @Fecha_pedido = '2026-11-27', @Fecha_entrega = '2026-11-30',
                @Modelo_torta = 'Benchmark SP', @Nombre_personalizado = 'Test',
                @Peso = 2.0, @Adelanto = 50.0, @Precio_pedido = 120.0,
                @Id_producto = 1, @Cantidad = 1;
            """
        )
        conn.rollback()
        t1 = time.perf_counter()
        tiempos_ms.append((t1 - t0) * 1000.0)
    return tiempos_ms

def medir_logica_en_aplicacion(conn):
    tiempos_ms = []
    cur = conn.cursor()
    for _ in range(ITERACIONES):
        t0 = time.perf_counter()
        cur.execute("SELECT 1 FROM dbo.Cliente WHERE Id_cliente = ?", (1,))
        _ = cur.fetchone()
        cur.execute("SELECT Precio FROM dbo.Producto WHERE Id_producto = ?", (1,))
        precio_cat = cur.fetchone()[0]
        cur.execute(
            """
            SET NOCOUNT ON; INSERT INTO dbo.Pedido (
                Fecha_pedido, Fecha_entrega, Modelo_torta, Nombre_personalizado,
                Peso, Adelanto, Estado, Precio_pedido, Id_cliente
            ) 
            VALUES ('2026-11-27', '2026-11-30', 'Benchmark App', 'Test', 2.0, 50.0, 'Pendiente', 120.0, 1); SELECT CAST(SCOPE_IDENTITY() AS INT);
            """
        )
        nuevo_id = cur.fetchone()[0]
        cur.execute(
            "INSERT INTO dbo.DetallePedido (Id_pedido, Id_producto, Cantidad, Precio_unitario) VALUES (?, ?, ?, ?)",
            (nuevo_id, 1, 1, precio_cat),
        )
        cur.execute(
            """
            SELECT COUNT(*) FROM dbo.RecetaProducto rp
            INNER JOIN dbo.Ingrediente i ON rp.Id_ingrediente = i.Id_ingrediente
            WHERE rp.Id_producto = ? AND i.Stock_actual < rp.Cantidad * ?
            """,
            (1, 1),
        )
        if cur.fetchone()[0] == 0:
            cur.execute(
                """
                UPDATE i SET i.Stock_actual = i.Stock_actual - rp.Cantidad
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
    conn = get_connection()
    try:
        medir_logica_en_bd(conn)
        sp_times = medir_logica_en_bd(conn)
        app_times = medir_logica_en_aplicacion(conn)
        sp_avg, app_avg = statistics.mean(sp_times), statistics.mean(app_times)
        sp_med, app_med = statistics.median(sp_times), statistics.median(app_times)
        mejora = ((app_avg - sp_avg) / app_avg) * 100.0 if app_avg > 0 else 0.0
        print(f"=== RESULTADOS REALES DEL BENCHMARK (n = {ITERACIONES} iteraciones) ===")
        print(f"Enfoque 1 - Logica en BD (SP + Triggers):  Promedio = {sp_avg:.2f} ms | Mediana = {sp_med:.2f} ms")
        print(f"Enfoque 2 - Capa de Aplicacion (6 viajes): Promedio = {app_avg:.2f} ms | Mediana = {app_med:.2f} ms")
        print(f"Reduccion de latencia medida:              {mejora:.1f}%")
        with open("resultados_benchmark_sp_vs_app.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(["Iteracion", "SP_en_BD_ms", "Capa_Aplicacion_ms"])
            for idx, (s, a) in enumerate(zip(sp_times, app_times), 1):
                w.writerow([idx, f"{s:.4f}", f"{a:.4f}"])
    finally:
        conn.close()

if __name__ == "__main__":
    main()
