package pe.sdj.matricula.service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.annotation.PostConstruct;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.stereotype.Service;
import pe.sdj.matricula.common.BusinessException;
import pe.sdj.matricula.config.AppProperties;
import pe.sdj.matricula.dto.MatriculaDtos.MatriculaDto;
import pe.sdj.matricula.dto.PagoDtos.WebhookPago;
import pe.sdj.matricula.security.UsuarioActual;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.time.Clock;
import java.util.HexFormat;

/**
 * Banco simulado (app.integraciones.banco.modo=stub): permite que el apoderado "pague" desde la web.
 * No toca la matrícula directamente: arma la misma confirmación firmada que enviaría el banco y la pasa
 * por el webhook (CU-16), así se prueba el flujo real completo. Prohibido en el perfil prod.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class BancoSimuladoService {

    static final String PROVEEDOR = "demo-bank";

    private final AppProperties props;
    private final Environment env;
    private final MatriculaService matriculas;
    private final PagoWebhookService webhook;
    private final ObjectMapper om;
    private final Clock clock;
    private final SecureRandom random = new SecureRandom();

    @PostConstruct
    void validarPerfil() {
        if (esStub() && env.acceptsProfiles(Profiles.of("prod"))) {
            throw new IllegalStateException("El banco simulado no puede usarse en el perfil prod");
        }
    }

    public boolean disponible() {
        return esStub() && !env.acceptsProfiles(Profiles.of("prod")) && secreto() != null;
    }

    public MatriculaDto pagar(Long matriculaId, UsuarioActual u) {
        if (!disponible()) {
            throw BusinessException.notFound("El pago en línea no está disponible.");
        }
        MatriculaService.PorPagar p = matriculas.porPagar(matriculaId, u);
        String operacion = "WEB-%d-%06d".formatted(clock.millis(), random.nextInt(1_000_000));
        WebhookPago confirmacion = new WebhookPago(p.codigo(), operacion, p.monto(), clock.instant(), "BANCA_WEB", "PAGADO");

        byte[] cuerpo;
        try {
            cuerpo = om.writeValueAsBytes(confirmacion);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("No se pudo armar la confirmación del banco simulado", e);
        }
        log.info("Banco simulado: pago de {} (op. {}) para la matrícula {}", p.codigo(), operacion, matriculaId);
        webhook.recibir(PROVEEDOR, cuerpo, "sha256=" + firmar(cuerpo));
        return matriculas.obtener(matriculaId, u);
    }

    private boolean esStub() {
        return "stub".equalsIgnoreCase(props.getIntegraciones().getBanco().getModo());
    }

    private String secreto() {
        String s = props.getIntegraciones().getWebhookSecrets().get(PROVEEDOR);
        return s == null || s.isBlank() ? null : s;
    }

    private String firmar(byte[] cuerpo) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secreto().getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            return HexFormat.of().formatHex(mac.doFinal(cuerpo));
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException("No se pudo firmar la confirmación del banco simulado", e);
        }
    }
}
