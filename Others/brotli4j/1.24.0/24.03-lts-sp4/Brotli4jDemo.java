package demo;

import com.aayushatharva.brotli4j.Brotli4jLoader;
import com.aayushatharva.brotli4j.decoder.Decoder;
import com.aayushatharva.brotli4j.decoder.DecoderJNI;
import com.aayushatharva.brotli4j.decoder.DirectDecompress;
import com.aayushatharva.brotli4j.encoder.Encoder;

import java.nio.charset.StandardCharsets;

public class Brotli4jDemo {
    public static void main(String[] args) throws Exception {
        Brotli4jLoader.ensureAvailability();
        String text = "Brotli4j provides Brotli compression and decompression for Java.";
        byte[] compressed = Encoder.compress(text.getBytes(StandardCharsets.UTF_8));
        DirectDecompress directDecompress = Decoder.decompress(compressed);
        if (directDecompress.getResultStatus() == DecoderJNI.Status.DONE) {
            String decompressed = new String(directDecompress.getDecompressedData(), StandardCharsets.UTF_8);
            System.out.println("Original size: " + text.length());
            System.out.println("Compressed size: " + compressed.length);
            System.out.println("Decompressed: " + decompressed);
            if (!text.equals(decompressed)) {
                throw new IllegalStateException("Decompressed data does not match original");
            }
        } else {
            throw new IllegalStateException("Decompression failed: " + directDecompress.getResultStatus());
        }
    }
}
