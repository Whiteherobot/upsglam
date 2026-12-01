package ec.edu.ups.upsglam.config;

import java.nio.charset.StandardCharsets;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.reactive.EnableWebFluxSecurity;
import org.springframework.security.config.web.server.ServerHttpSecurity;
import org.springframework.security.web.server.SecurityWebFilterChain;
import org.springframework.security.web.server.ServerAuthenticationEntryPoint;

import reactor.core.publisher.Mono;

/** Todo pide el JWT de Supabase Auth, menos /api/salud (la app la usa para "Probar" el servidor). */
@Configuration
@EnableWebFluxSecurity
public class Seguridad {

    private static final String SESION_VENCIDA =
            "{\"error\":\"sesion_expirada\",\"mensaje\":\"Falta la sesión o venció; inicia sesión de nuevo.\"}";

    @Bean
    SecurityWebFilterChain cadena(ServerHttpSecurity http) {
        return http
                .csrf(ServerHttpSecurity.CsrfSpec::disable)
                .authorizeExchange(rutas -> rutas
                        .pathMatchers("/api/salud").permitAll()
                        .anyExchange().authenticated())
                .oauth2ResourceServer(o -> o
                        .jwt(Customizer.withDefaults())
                        .authenticationEntryPoint(respuestaSinSesion()))
                .build();
    }

    private ServerAuthenticationEntryPoint respuestaSinSesion() {
        return (intercambio, error) -> {
            var respuesta = intercambio.getResponse();
            respuesta.setStatusCode(HttpStatus.UNAUTHORIZED);
            respuesta.getHeaders().setContentType(MediaType.APPLICATION_JSON);
            byte[] cuerpo = SESION_VENCIDA.getBytes(StandardCharsets.UTF_8);
            return respuesta.writeWith(Mono.just(respuesta.bufferFactory().wrap(cuerpo)));
        };
    }
}
