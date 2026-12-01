package com.nhantr.chat_service.client;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.UUID;

@Component
public class NotificationClient {
    private static final Logger log = LoggerFactory.getLogger(NotificationClient.class);
    private final RestClient client;
    private final String internalApiKey;

    protected NotificationClient() {
        this.client = null;
        this.internalApiKey = null;
    }

    @Autowired
    public NotificationClient(
            @Value("${clients.notification.base-url}") String baseUrl,
            @Value("${app.internal-api-key}") String internalApiKey
    ) {
        this.client = com.nhantr.common.web.RequestTracing.restClientBuilder().baseUrl(baseUrl).build();
        this.internalApiKey = internalApiKey;
    }

    public void chatMessage(Long receiverId, Long senderId, Long messageId, String body) {
        try {
            client.post().uri("/internal/v1/notifications/chat-message")
                    .header("X-Internal-Api-Key", internalApiKey)
                    .header("Idempotency-Key", UUID.nameUUIDFromBytes(("chat:" + messageId).getBytes()).toString())
                    .body(new Event(receiverId, senderId, messageId, null, body))
                    .retrieve().toBodilessEntity();
        } catch (RuntimeException exception) {
            log.warn("event=chat_notification_transport status=unavailable");
        }
    }

    private record Event(Long userId, Long actorUserId, Long referenceId, String title, String body) {}
}
