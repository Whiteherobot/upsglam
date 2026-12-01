package ec.edu.ups.upsglam.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/** Valores de application.properties que vienen del entorno (.env). */
@ConfigurationProperties("upsglam")
public record Propiedades(Supabase supabase, Gpu gpu) {

    public record Supabase(String url, String claveServicio) {}

    public record Gpu(String url, int esperaSegundos) {}

    /** URL de una imagen en un bucket público (resultados, avatares). */
    public String urlPublica(String bucket, String ruta) {
        return supabase.url() + "/storage/v1/object/public/" + bucket + "/" + ruta;
    }
}
