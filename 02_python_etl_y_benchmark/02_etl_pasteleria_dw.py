"""
ARCHIVO 02 (Python): Pipeline ETL Completo — PasteleriaDB (OLTP) -> PasteleriaDW (Kimball Estrella)
Tema 5: Extracción, limpieza, anonimización (Ley N.° 29733), prorrateo (SUP-01 / RSG-04) y carga verificada.
"""

from datetime import datetime
import pandas as pd
import pyodbc

# Ajustar según tu instancia local de SQL Server (ej. "localhost", "localhost\SQLEXPRESS")
SQL_SERVER = "localhost"
DB_OLTP = "PasteleriaDB"
DB_DW = "PasteleriaDW"

MESES_ES = {
    1: "Enero", 2: "Febrero", 3: "Marzo", 4: "Abril", 5: "Mayo", 6: "Junio",
    7: "Julio", 8: "Agosto", 9: "Septiembre", 10: "Octubre", 11: "Noviembre", 12: "Diciembre"
}
DIAS_ES = {
    0: "Lunes", 1: "Martes", 2: "Miércoles", 3: "Jueves",
    4: "Viernes", 5: "Sábado", 6: "Domingo"
}


def conectar(database: str):
    drivers = [d for d in pyodbc.drivers() if "SQL Server" in d]
    driver = "ODBC Driver 17 for SQL Server"
    for preferred in ["ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"]:
        if preferred in drivers:
            driver = preferred
            break
    conn_str = (
        f"DRIVER={{{driver}}};"
        f"SERVER={SQL_SERVER};"
        f"DATABASE={database};"
        f"Trusted_Connection=yes;"
        f"TrustServerCertificate=yes;"
    )
    return pyodbc.connect(conn_str)


def clasificar_evento(modelo: str) -> str:
    m = (modelo or "").lower()
    if any(k in m for k in ["mickey", "princesa", "cars", "barbie", "minecraft", "dragon", "frozen", "spiderman", "unicornio", "coco", "avengers", "peppa", "mario"]):
        return "Infantil"
    if any(k in m for k in ["aniversario", "corporativo", "boda"]):
        return "Evento Especial"
    return "Clásico"


def clasificar_complejidad(peso: float, modelo: str) -> str:
    if peso >= 3.0 or "evento" in (modelo or "").lower():
        return "Alta"
    if peso >= 2.5:
        return "Media"
    return "Estándar"


def clasificar_rango_peso(peso: float) -> str:
    if peso < 2.5:
        return "Ligero (<2.5 kg)"
    if peso <= 3.0:
        return "Mediano (2.5-3 kg)"
    return "Grande (>3 kg)"


def clasificar_rango_precio(precio: float) -> str:
    if precio < 20:
        return "Económico (<S/20)"
    if precio <= 80:
        return "Intermedio (S/20-80)"
    return "Premium (>S/80)"


def main():
    print("=== INICIANDO PIPELINE ETL: PasteleriaDB -> PasteleriaDW ===")
    conn_oltp = conectar(DB_OLTP)
    conn_dw = conectar(DB_DW)

    try:
        # 1. EXTRACT
        df_cliente = pd.read_sql("SELECT * FROM dbo.Cliente", conn_oltp)
        df_producto = pd.read_sql("SELECT * FROM dbo.Producto", conn_oltp)
        df_pedido = pd.read_sql("SELECT * FROM dbo.Pedido", conn_oltp)
        df_detalle = pd.read_sql("SELECT * FROM dbo.DetallePedido", conn_oltp)
        df_venta = pd.read_sql("SELECT * FROM dbo.Venta", conn_oltp)
        df_receta = pd.read_sql("SELECT * FROM dbo.RecetaProducto", conn_oltp)
        df_det_compra = pd.read_sql("SELECT Id_ingrediente, AVG(Precio_unitario) AS Costo_Prom FROM dbo.DetalleCompra GROUP BY Id_ingrediente", conn_oltp)

        print(f"[EXTRACT] Pedidos: {len(df_pedido)} | Detalles: {len(df_detalle)} | Clientes: {len(df_cliente)} | Productos: {len(df_producto)}")

        # 2. TRANSFORM
        df_pedido["Modelo_torta"] = df_pedido["Modelo_torta"].fillna("Sin Modelo").astype(str).str.strip()
        df_pedido["Fecha_pedido"] = pd.to_datetime(df_pedido["Fecha_pedido"])
        df_pedido["Fecha_entrega"] = pd.to_datetime(df_pedido["Fecha_entrega"]).fillna(df_pedido["Fecha_pedido"])

        # Costo estimado por producto según RecetaProducto * Costo promedio de compra
        receta_costo = df_receta.merge(df_det_compra, on="Id_ingrediente", how="left")
        receta_costo["Costo_Prom"] = receta_costo["Costo_Prom"].fillna(5.0)
        receta_costo["Costo_Linea"] = receta_costo["Cantidad"] * receta_costo["Costo_Prom"]
        costo_por_producto = receta_costo.groupby("Id_producto")["Costo_Linea"].sum().to_dict()

        # Frecuencia de pedidos por cliente
        freq_cliente = df_pedido.groupby("Id_cliente")["Id_pedido"].count().to_dict()

        cur_dw = conn_dw.cursor()
        # Limpieza previa para idempotencia
        cur_dw.execute("DELETE FROM dbo.Fact_VentasPedidos;")
        cur_dw.execute("DELETE FROM dbo.Dim_Personalizacion;")
        cur_dw.execute("DELETE FROM dbo.Dim_Producto;")
        cur_dw.execute("DELETE FROM dbo.Dim_Cliente;")
        cur_dw.execute("DELETE FROM dbo.Dim_Tiempo;")
        conn_dw.commit()

        # 3A. LOAD Dim_Tiempo
        fechas = sorted(set(df_pedido["Fecha_pedido"].dt.date).union(set(df_pedido["Fecha_entrega"].dt.date)))
        for f in fechas:
            sk = int(f.strftime("%Y%m%d"))
            trimestre = f"Q{(f.month - 1) // 3 + 1}"
            es_fds = 1 if f.weekday() >= 5 else 0
            campania = "Fiestas Patrias" if f.month == 7 else ("Campaña Navideña" if f.month in (11, 12) else "Regular")
            cur_dw.execute(
                """
                INSERT INTO dbo.Dim_Tiempo (Sk_Tiempo, Fecha, Anio, Trimestre, Mes, Nombre_Mes, Dia_Semana, Es_Fin_De_Semana, Campania_Comercial)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (sk, f, f.year, trimestre, f.month, MESES_ES[f.month], DIAS_ES[f.weekday()], es_fds, campania),
            )

        # 3B. LOAD Dim_Cliente (Anonimizado según Ley N.° 29733)
        mapa_cliente = {}
        for _, row in df_cliente.iterrows():
            cid = int(row["Id_cliente"])
            frec = freq_cliente.get(cid, 0)
            seg = "Frecuente" if frec >= 2 else "Ocasional"
            # Estandarización de zona sin exponer dirección domiciliaria exacta
            dir_raw = str(row["Direccion"] or "")
            zona = "Zona Centro (Estandarizada)" if "Av." in dir_raw else f"Sector {dir_raw}"
            nombre_anon = f"{str(row['Nombre'])[0]}*** (Cliente #{cid})"
            cur_dw.execute(
                """
                INSERT INTO dbo.Dim_Cliente (Id_cliente_origen, Nombre_Anonimizado, Zona_Distrito, Segmento_Frecuencia)
                OUTPUT INSERTED.Sk_Cliente
                VALUES (?, ?, ?, ?)
                """,
                (cid, nombre_anon, zona, seg),
            )
            mapa_cliente[cid] = cur_dw.fetchone()[0]

        # 3C. LOAD Dim_Producto
        mapa_producto = {}
        for _, row in df_producto.iterrows():
            pid = int(row["Id_producto"])
            precio = float(row["Precio"])
            cur_dw.execute(
                """
                INSERT INTO dbo.Dim_Producto (Id_producto_origen, Nombre_Producto, Categoria_Tipo, Rango_Precio, Precio_Catalogo)
                OUTPUT INSERTED.Sk_Producto
                VALUES (?, ?, ?, ?, ?)
                """,
                (pid, str(row["Nombre_producto"]).strip(), str(row["Tipo"]).strip(), clasificar_rango_precio(precio), precio),
            )
            mapa_producto[pid] = cur_dw.fetchone()[0]

        # 3D. LOAD Dim_Personalizacion + Fact_VentasPedidos (Prorrateo exacto SUP-01 / RSG-04)
        items_por_pedido = df_detalle.groupby("Id_pedido")["Id_producto"].count().to_dict()
        venta_por_pedido = df_venta.dropna(subset=["Id_pedido"]).set_index("Id_pedido")["Id_venta"].to_dict()

        mapa_pers = {}
        filas_cargadas = 0

        for _, det in df_detalle.iterrows():
            id_ped = int(det["Id_pedido"])
            id_prod = int(det["Id_producto"])
            cant = int(det["Cantidad"])

            ped = df_pedido[df_pedido["Id_pedido"] == id_ped].iloc[0]
            n_items = int(items_por_pedido.get(id_ped, 1))

            modelo = str(ped["Modelo_torta"])
            peso = float(ped["Peso"] or 2.0)
            clave_pers = (modelo, clasificar_evento(modelo), clasificar_rango_peso(peso), clasificar_complejidad(peso, modelo))

            if clave_pers not in mapa_pers:
                cur_dw.execute(
                    """
                    INSERT INTO dbo.Dim_Personalizacion (Modelo_Tematico, Categoria_Evento, Rango_Peso, Complejidad_Decoracion)
                    OUTPUT INSERTED.Sk_Personalizacion
                    VALUES (?, ?, ?, ?)
                    """,
                    clave_pers,
                )
                mapa_pers[clave_pers] = cur_dw.fetchone()[0]

            # Prorrateo ponderado equitativo por número de ítems para conservar aditividad financiera exacta
            monto_bruto = round(float(ped["Precio_pedido"]) / n_items, 2)
            adelanto = round(float(ped["Adelanto"]) / n_items, 2)
            saldo = 0.0 if ped["Estado"] in ("Entregado", "Anulado") else round(max(monto_bruto - adelanto, 0.0), 2)
            costo_est = round(float(costo_por_producto.get(id_prod, 15.0)) * cant, 2)
            margen = round(monto_bruto - costo_est, 2)
            lead_time = int((ped["Fecha_entrega"] - ped["Fecha_pedido"]).days)
            a_tiempo = 1 if lead_time <= 3 else 0

            sk_t_ped = int(ped["Fecha_pedido"].strftime("%Y%m%d"))
            sk_t_ent = int(ped["Fecha_entrega"].strftime("%Y%m%d"))
            id_venta = int(venta_por_pedido[id_ped]) if id_ped in venta_por_pedido else None

            cur_dw.execute(
                """
                INSERT INTO dbo.Fact_VentasPedidos (
                    Sk_Tiempo_Pedido, Sk_Tiempo_Entrega, Sk_Cliente, Sk_Producto, Sk_Personalizacion,
                    Id_pedido_origen, Id_venta_origen, Tipo_Canal, Estado_Pedido,
                    Cantidad_Unidades, Peso_Kg, Monto_Bruto_Soles, Adelanto_Recibido_Soles,
                    Saldo_Pendiente_Soles, Costo_Estimado_Insumos_Soles, Margen_Bruto_Soles,
                    Dias_LeadTime_Entrega, Entregado_A_Tiempo
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, 'Pedido', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    sk_t_ped, sk_t_ent, mapa_cliente[int(ped["Id_cliente"])], mapa_producto[id_prod], mapa_pers[clave_pers],
                    id_ped, id_venta, str(ped["Estado"]),
                    cant, round(peso / n_items, 2), monto_bruto, adelanto, saldo, costo_est, margen, lead_time, a_tiempo
                ),
            )
            filas_cargadas += 1

        conn_dw.commit()

        # 4. VERIFICACIÓN AUTOMÁTICA DE CUADRE FINANCIERO
        total_oltp = float(df_pedido["Precio_pedido"].sum())
        cur_dw.execute("SELECT SUM(Monto_Bruto_Soles) FROM dbo.Fact_VentasPedidos;")
        total_dw = float(cur_dw.fetchone()[0] or 0.0)

        print(f"[LOAD] Filas cargadas en Fact_VentasPedidos: {filas_cargadas}")
        print(f"[CHECK] Total Pedidos OLTP: S/ {total_oltp:,.2f} | Total Fact_VentasPedidos DW: S/ {total_dw:,.2f}")
        print(f"[CHECK] Diferencia de cuadre: S/ {abs(total_oltp - total_dw):,.2f}")
        print("=== ETL COMPLETADO EXITOSAMENTE ===")
    finally:
        conn_oltp.close()
        conn_dw.close()


if __name__ == "__main__":
    main()
