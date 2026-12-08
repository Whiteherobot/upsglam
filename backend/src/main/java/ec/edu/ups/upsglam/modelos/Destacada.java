package ec.edu.ups.upsglam.modelos;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Historias destacadas del perfil: un título y sus historias (vencidas o no), en orden. */
public record Destacada(UUID id, String titulo, Instant creada, List<Historia> historias) {}
