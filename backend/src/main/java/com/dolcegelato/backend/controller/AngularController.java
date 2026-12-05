package com.dolcegelato.backend.controller;

import io.swagger.v3.oas.annotations.Hidden;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

// Despliegue: Angular se sirve desde este mismo backend (carpeta static/).
// Si alguien recarga la página o abre un enlace directo como /seguimiento/K7M2QX9P o /atencion,
// Spring no tiene ese archivo y respondería 404. Aquí se devuelve index.html y el router de Angular
// muestra la página correcta.
// Mantener esta lista igual a las rutas de frontend/src/app/app.routes.ts.
// @Hidden: no es parte de la API, así que no aparece en Swagger
@Hidden
@Controller
public class AngularController {

    @GetMapping({
            "/pedido", "/pedido/{codigo}",
            "/seguimiento", "/seguimiento/{codigo}",
            "/login", "/registro", "/mis-pedidos",
            "/atencion", "/atencion/**",
            "/cocina", "/reparto",
            "/admin", "/admin/**"
    })
    public String paginaAngular() {
        return "forward:/index.html";
    }
}
