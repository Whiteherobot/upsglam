package ec.edu.ups.upsglam.config;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.reactive.function.client.WebClient;

/** Los dos servicios externos que llama el backend, sin bloquear hilos. */
@Configuration
public class Clientes {

    // Las fotos procesadas pesan más que los 256 KB que Spring acepta por defecto.
    private static final int MAX_RESPUESTA_BYTES = 30 * 1024 * 1024;

    @Bean
    @Qualifier("gpu")
    WebClient gpu(WebClient.Builder constructor, Propiedades propiedades) {
        return constructor.baseUrl(propiedades.gpu().url())
                .codecs(codecs -> codecs.defaultCodecs().maxInMemorySize(MAX_RESPUESTA_BYTES))
                .build();
    }

    @Bean
    @Qualifier("auth")
    WebClient auth(WebClient.Builder constructor, Propiedades propiedades) {
        String clave = propiedades.supabase().claveServicio();
        return constructor.baseUrl(propiedades.supabase().url() + "/auth/v1")
                .defaultHeader("apikey", clave)
                .defaultHeader("Authorization", "Bearer " + clave)
                .build();
    }

    @Bean
    @Qualifier("storage")
    WebClient storage(WebClient.Builder constructor, Propiedades propiedades) {
        String clave = propiedades.supabase().claveServicio();
        return constructor.baseUrl(propiedades.supabase().url() + "/storage/v1")
                .defaultHeader("apikey", clave)
                .defaultHeader("Authorization", "Bearer " + clave)
                .build();
    }
}
