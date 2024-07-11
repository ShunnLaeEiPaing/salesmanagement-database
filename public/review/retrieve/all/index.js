
function fetchUserReviews() {
	const token = localStorage.getItem("token");
	console.log("Token:", token);

	return fetch(`/reviews/retrieve/all`, {
		method: 'GET',
		headers: {
			'Authorization' : `Bearer ${token}`
		}
	})
		.then(function (response) {
			console.log("Response status:", response.status);
			if(!response.ok){
				throw new Error('Network response was not ok'+ response.statusText);
			}
			return response.json();
		})
		.then(function (body) {
			console.log("Response Body: ", body);
			if (body.error) throw new Error(body.error);
			// const reviews = body.review;
			// console.log(reviews);
			const reviewContainerDiv = document.querySelector('#review-container');
			reviewContainerDiv.innerHTML = '';

			if (!body || body.length === 0){
				reviewContainerDiv.innerHTML = '<p>No reviews found.</p>';
				return;
			}

			body.forEach(function (review) {
				const reviewDiv = document.createElement('div');
				reviewDiv.classList.add('review-row');

				let ratingStars = '';
				for (let i = 0; i < review.rating; i++) {
					ratingStars += '⭐';
				}

				reviewDiv.innerHTML = `
					<h3>Review ID: ${review.reviewId}</h3>
					<p>Product Name: ${review.productName}</p>
					<p>Rating: ${ratingStars}</p>
					<p>Review Text: ${review.reviewText}</p>
					<p>Review Date: ${review.reviewDate ? review.reviewDate.slice(0, 10) : ""}</p>
					<button class="update-button">Update</button>
					<button class="delete-button">Delete</button>
				`;

				reviewDiv.querySelector('.update-button').addEventListener('click', function() {
					localStorage.setItem("reviewId", review.reviewId);
					window.location.href = `/review/update`;
				});

				reviewDiv.querySelector('.delete-button').addEventListener('click', function() {
					localStorage.setItem("reviewId", review.reviewId);
					window.location.href = `/review/delete`;
				});

				reviewContainerDiv.appendChild(reviewDiv);
			});
		})
		.catch(function (error) {
			console.error(error);
		});
}

document.addEventListener('DOMContentLoaded', function () {
	console.log('DOM fully loaded.')
	fetchUserReviews()
		.catch(function (error) {
			// Handle error
			console.error(error);
		});
});