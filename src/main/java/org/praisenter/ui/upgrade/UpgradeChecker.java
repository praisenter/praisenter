package org.praisenter.ui.upgrade;

import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CompletionException;

import org.praisenter.Constants;
import org.praisenter.Version;

public final class UpgradeChecker {
	private final URI versionUri;

	public UpgradeChecker() {
		this(URI.create(Constants.UPGRADE_VERSION_CHECK_URL));
	}

	UpgradeChecker(URI versionUri) {
		this.versionUri = versionUri;
	}

	public CompletableFuture<Version> getLatestReleaseVersion() {
		return CompletableFuture.supplyAsync(() -> {
			try {
				// use HttpURLConnection instead of HttpClient on Windows in appx confinement
				// JAVABUG [Windows] HttpClient fails in appx confinement https://bugs.openjdk.org/browse/JDK-8312215
				HttpURLConnection connection = (HttpURLConnection) this.versionUri.toURL().openConnection();
				try {
					connection.setInstanceFollowRedirects(false);
					int status = connection.getResponseCode();
					if (status == -1) {
						throw new IOException("Unable to read the update response status.");
					}

					InputStream responseStream = status >= 400 ? connection.getErrorStream() : connection.getInputStream();
					String body;
					try (InputStream stream = responseStream) {
						body = stream == null ? "" : new String(stream.readAllBytes(), StandardCharsets.UTF_8);
					}
					if (status >= 200 && status < 300) {
						return Version.parse(body.trim());
					}
					throw new IOException("Update check failed with HTTP status " + status + (body.isEmpty() ? "" : ": " + body));
				} finally {
					connection.disconnect();
				}
			} catch (IOException e) {
				throw new CompletionException(e);
			}
		});
	}
}
