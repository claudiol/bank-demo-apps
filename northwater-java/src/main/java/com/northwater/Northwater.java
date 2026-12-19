package com.northwater;

import io.javalin.Javalin;
import java.net.InetAddress;
import java.nio.file.Path;

public final class Northwater {
    private Northwater() {}

    @SuppressWarnings("PMD.SystemPrintln")
    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "8080"));
        String host = listenHost();
        Path database = Path.of(System.getenv().getOrDefault("NORTHWATER_DB", "data/northwater.db"));
        Javalin app = BankApp.create(database);
        app.start(host, port);
        System.out.println("Northwater demo is listening on " + host + ":" + port);
        System.out.println("Avery Chen    avery@northwater.demo");
        System.out.println("Jordan Hale   jordan@northwater.demo");
        System.out.println("Password      " + SeedData.DEMO_PASSWORD);
    }

    static String listenHost() {
        String host = System.getenv("NORTHWATER_HOST");
        if (host == null || host.isBlank()) {
            return InetAddress.getLoopbackAddress().getHostAddress();
        }
        return host.trim();
    }
}
