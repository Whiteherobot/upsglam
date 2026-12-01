package ec.edu.ups.upsglam.modelos;

import java.util.List;

public record Filtro(String clave, String nombre, String descripcion, List<String> niveles) {}
