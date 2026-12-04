package ec.edu.ups.upsglam.modelos;

import java.util.UUID;

public record EntradaHistoria(UUID autorId, Perfil autor, Historia historia) {}
