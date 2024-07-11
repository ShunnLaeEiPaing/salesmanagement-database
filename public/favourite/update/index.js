window.addEventListener('DOMContentLoaded', function () {
    const token = localStorage.getItem('token');
    const favId = parseInt(localStorage.getItem('favId'));

    const form = document.querySelector('form'); // Only have 1 form in this HTML
    if (!form) {
        console.error('Form not found');
        return;
    }

    const favIdInput = form.querySelector('input[name=favId]');
    if (favIdInput) {
        favIdInput.value = favId;
    } else {
        console.error('ID input not found');
    }

    form.onsubmit = function (e) {
        e.preventDefault(); // prevent using the default submit behavior

        const remarkInput = form.querySelector('textarea[name=remark]');

         if (!remarkInput){
            console.error('Remark not found');
        }

        const remark = remarkInput.value;

        // update review details by reviewId using fetch API with method PUT
        fetch(`/favourite/update/${favId}`, {
            method: "PUT",
            headers: {
                Authorization: `Bearer ${token}`,
                "Content-Type": "application/json",
            },
            body: JSON.stringify({
                remark: remark
            }),
        })
            .then(function (response) {
                if (response.ok) {
                    alert(`Remark updated!`);
                    remarkInput.value = "";
                    window.location.href = '/favourite';
                } else {
                    // If fail, show the error message
                    response.json().then(function (data) {
                        alert(`Error updating review - ${data.error}`);
                    });
                }
            })
            .catch(function (error) {
                alert(`Error updating review`);
            });
    };
});
