package ec.edu.ups.upsglam.modelos;

import java.util.List;

public record GrupoHistorias(Perfil autor, boolean todasVistas, List<Historia> historias) {}
