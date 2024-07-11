
function fetchfavItems() {
	const token = localStorage.getItem("token");
	console.log("Token:", token);

	return fetch(`/favourite/retrieve`, {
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
			const favItem = document.querySelector('#favProduct');
			favItem.innerHTML = '';

			if (!body || body.length === 0){
				favItem.innerHTML = '<p>No favourite item found.</p>';
				return;
			}

			body.forEach(function (fav) {
				const itemDiv = document.createElement('div');
				itemDiv.classList.add('fav-row');

				itemDiv.innerHTML = `
					<h3>favourite item ID: ${fav.favId}</h3>
					<p>Product Name: ${fav.productName}</p>
					<p>remark: ${fav.remark}</p>
					<p>created at: ${fav.createdAt ? fav.createdAt.slice(0,10) : ""}</p>
					<button class="update-button">Update</button>
					<button class="delete-button">Delete</button>
				`;

				itemDiv.querySelector('.update-button').addEventListener('click', function() {
					localStorage.setItem("favId", fav.favId);
					window.location.href = `/favourite/update`;
				});

				itemDiv.querySelector('.delete-button').addEventListener('click', function() {
					localStorage.setItem("favId", fav.favId);
					window.location.href = `/favourite/delete`;
				});

				favItem.appendChild(itemDiv);
			});
		})
		.catch(function (error) {
			console.error(error);
		});
}

document.addEventListener('DOMContentLoaded', function () {
	console.log('DOM fully loaded.')
	fetchfavItems()
		.catch(function (error) {
			// Handle error
			console.error(error);
		});
});