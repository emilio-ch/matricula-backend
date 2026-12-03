package pe.sdj.matricula.web;

import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import pe.sdj.matricula.common.ApiResponse;
import pe.sdj.matricula.dto.MatriculaDtos.MatriculaDto;
import pe.sdj.matricula.security.UsuarioActual;
import pe.sdj.matricula.service.BancoSimuladoService;

/** Pago desde la web con el banco simulado (solo cuando app.integraciones.banco.modo=stub). */
@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
@Tag(name = "Pagos")
public class PagoEnLineaController {

    private final BancoSimuladoService banco;

    public record DisponibilidadDto(boolean disponible) {
    }

    /** El frontend lo usa para mostrar u ocultar el botón "Pagar". */
    @GetMapping("/pagos/en-linea")
    public ApiResponse<DisponibilidadDto> disponibilidad() {
        return ApiResponse.ok(new DisponibilidadDto(banco.disponible()));
    }

    @PostMapping("/matriculas/{id}/pago-en-linea")
    @PreAuthorize("hasAuthority('GENERAR_CODIGO_PAGO')")
    public ApiResponse<MatriculaDto> pagar(@AuthenticationPrincipal UsuarioActual u, @PathVariable Long id) {
        return ApiResponse.ok(banco.pagar(id, u));
    }
}
