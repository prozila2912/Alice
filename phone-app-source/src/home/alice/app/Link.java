package home.alice.app;

import java.io.DataInputStream;
import java.io.IOException;
import java.net.DatagramPacket;
import java.net.DatagramSocket;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.net.SocketTimeoutException;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import javax.crypto.Cipher;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.PBEKeySpec;
import javax.crypto.spec.SecretKeySpec;

/** The encrypted Wi-Fi link to Alice on the PC. The other end is link.js. Plain Java, so it can be tested on the PC too. */
final class Link {
    static final int PORT = 47821;
    private static final int LIMIT = 16 * 1024 * 1024;
    private final byte[] key;
    private final int port;
    private final SecureRandom random = new SecureRandom();
    private volatile Socket current;

    Link(byte[] key, int port) { this.key = key; this.port = port; }

    static String clean(String code) { return code.toUpperCase(Locale.ROOT).replaceAll("[^A-Z0-9]", ""); }

    static byte[] makeKey(String code) throws GeneralSecurityException {
        PBEKeySpec spec = new PBEKeySpec(clean(code).toCharArray(), "alice-link-v1".getBytes(StandardCharsets.UTF_8), 200000, 256);
        return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
    }

    private byte[] crypt(int mode, byte[] nonce, byte[] aad, byte[] data, int from, int length) throws GeneralSecurityException {
        Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
        c.init(mode, new SecretKeySpec(key, "AES"), new GCMParameterSpec(128, nonce));
        c.updateAAD(aad);
        return c.doFinal(data, from, length);
    }

    private static byte[] join(String text, byte[] more) {
        byte[] a = text.getBytes(StandardCharsets.UTF_8), all = Arrays.copyOf(a, a.length + more.length);
        System.arraycopy(more, 0, all, a.length, more.length);
        return all;
    }

    /** Sends one message and waits for its answer. Throws SecurityException if the other end does not have the same code. */
    String send(String host, String json, int waitMs) throws IOException, GeneralSecurityException {
        byte[] nonce = new byte[12];
        random.nextBytes(nonce);
        byte[] body = json.getBytes(StandardCharsets.UTF_8);
        byte[] sealed = crypt(Cipher.ENCRYPT_MODE, nonce, "to-pc".getBytes(StandardCharsets.UTF_8), body, 0, body.length);
        try (Socket s = new Socket()) {
            current = s;
            try { s.connect(new InetSocketAddress(host, port), 2500); } catch (SocketTimeoutException e) { throw new java.net.ConnectException("The PC did not answer."); }
            s.setSoTimeout(waitMs);
            s.getOutputStream().write(ByteBuffer.allocate(16 + sealed.length).putInt(12 + sealed.length).put(nonce).put(sealed).array());
            s.getOutputStream().flush();
            DataInputStream in = new DataInputStream(s.getInputStream());
            int size;
            try { size = in.readInt(); } catch (java.io.EOFException e) { throw new SecurityException("The PC did not accept the code."); }
            if (size < 28 || size > LIMIT) throw new IOException("Unexpected answer.");
            byte[] data = new byte[size];
            in.readFully(data);
            return new String(crypt(Cipher.DECRYPT_MODE, Arrays.copyOf(data, 12), join("to-phone", nonce), data, 12, size - 12), StandardCharsets.UTF_8);
        } finally { current = null; }
    }

    /** Tries all addresses and, on the home network, a search, all at the same time. Returns the first address where the PC answers, or null. */
    String reach(List<String> hosts, List<InetAddress> everyone) {
        java.util.concurrent.LinkedBlockingQueue<String> found = new java.util.concurrent.LinkedBlockingQueue<>();
        for (String h : hosts) new Thread(() -> {
            try (Socket s = new Socket()) { s.connect(new InetSocketAddress(h, port), 3500); found.add(h); } catch (IOException | RuntimeException e) { found.add(""); }
        }).start();
        if (!everyone.isEmpty()) new Thread(() -> { String h = find(everyone); found.add(h == null ? "" : h); }).start();
        try {
            for (int left = hosts.size() + (everyone.isEmpty() ? 0 : 1); left > 0; left--) { String h = found.take(); if (!h.isEmpty()) return h; }
        } catch (InterruptedException ignored) { }
        return null;
    }

    /** Gives up on the question that is being answered now. */
    void cancel() {
        Socket s = current;
        if (s != null) new Thread(() -> { try { s.close(); } catch (IOException ignored) { } }).start();
    }

    /** Asks the home network where the PC is. Returns its address, or null. */
    String find(List<InetAddress> everyone) {
        byte[] ask = new byte[16];
        random.nextBytes(ask);
        byte[] out = join("ALICE1", ask);
        try (DatagramSocket s = new DatagramSocket()) {
            s.setBroadcast(true);
            s.setSoTimeout(700);
            for (int round = 0; round < 3; round++) {
                for (InetAddress a : everyone) { try { s.send(new DatagramPacket(out, out.length, a, port)); } catch (IOException ignored) { } }
                long end = System.currentTimeMillis() + 700;
                while (System.currentTimeMillis() < end) {
                    DatagramPacket p = new DatagramPacket(new byte[512], 512);
                    try { s.receive(p); } catch (SocketTimeoutException e) { break; }
                    if (p.getLength() < 28) continue;
                    try {
                        crypt(Cipher.DECRYPT_MODE, Arrays.copyOf(p.getData(), 12), join("find", ask), p.getData(), 12, p.getLength() - 12);
                        return p.getAddress().getHostAddress();
                    } catch (GeneralSecurityException ignored) { }   // somebody else's reply
                }
            }
        } catch (IOException ignored) { }
        return null;
    }
}
